#include "scanner.h"
#include <cmath>
namespace
{
struct Batch
{
    QByteArray v;
    void push(QVector3D p, QColor c)
    {
        const auto vertex = Vertex::point(p, c);
        v.append(reinterpret_cast<const char *>(&vertex), sizeof(Vertex));
    }
    void tri(QVector3D a, QVector3D b, QVector3D d, QColor c)
    {
        push(a, c);
        push(b, c);
        push(d, c);
    }
    void line(QVector3D p, QVector3D q, float width, QColor color)
    {
        auto t = QVector3D::crossProduct((q - p).normalized(), {0, 1, 0}).normalized() * width;
        tri(p - t, p + t, q + t, color);
        tri(q + t, q - t, p - t, color);
    }
    void draw(Surface &mesh)
    {
        mesh.upload(v, {}, QVector3D(-100, -10, -40), QVector3D(100, 14, 46));
    }
};
float cross(P a, P b)
{
    return a.x() * b.y() - a.y() * b.x();
}
QVector3D here(P p, float y)
{
    return {p.x(), float(Survey::deck(p.x())) + y, p.y()};
}
} // namespace
// Discharge particles share the animated lip. Ballistic positions are evaluated
// from release times so a replay needs no separate particle state.
void Scan::cascade(const Engine &sim)
{
    Batch batch;
    auto u = [](int i) { return (i * 7919 % 997) / 997.f; };
    const auto &p = sim.pose;
    double now = sim.held;
    for (int i = 1; i <= 360; i++)
    {
        double t0 = .45 + 2.25 * u(i);
        double t = now - t0;
        if (t < 0 || t > 1.)
            continue;
        float phase = float(t0 / 3);
        double tilt = qDegreesToRadians(5. - 47. * phase * phase * (3. - 2. * phase));
        double lift = qDegreesToRadians(p.lift);
        double dx = .574 + 3.109 * cos(lift) + 1.436 * sin(lift) + 2.14 * cos(tilt) + .44 * sin(tilt);
        double dy = 2.015 + 3.109 * sin(lift) - 1.436 * cos(lift) + 2.14 * sin(tilt) - .44 * cos(tilt);
        float y = dy - (.57 + u(i * 7)) * t - 4.905 * t * t;
        if (y < .09)
            continue;
        QVector3D pt(float(p.x + dx + (.88 + .56 * u(i * 21)) * t), float(Survey::deck(p.x) + y),
                     float(p.z + 2.38 * (u(i * 13) - .5)));
        float r = .065 + .135 * u(i * 29), a = float(8 * t + i);
        QVector3D x(cos(a) * r, sin(a) * r, 0), b(-sin(a) * r, cos(a) * r, 0), z(0, 0, r);
        QColor c = QColor::fromRgbF(.26 + .21 * u(i * 6), .233 + .18 * u(i * 6), .18 + .158 * u(i * 6));
        for (auto v : {z, -z})
        {
            batch.tri(pt + x, pt + b, pt + v, c);
            batch.tri(pt - x, pt + b, pt + v, c.lighter(115));
            batch.tri(pt + x, pt - b, pt + v, c.darker(133));
            batch.tri(pt - x, pt - b, pt + v, c.darker(115));
        }
    }
    batch.draw(*this);
}
void Scan::lane(const Engine &sim)
{
    Batch b;
    auto add = [&](int k, double a, double end) {
        auto &r = sim.map.edges[k];
        double sign = a < end ? 1 : -1;
        for (double s = a; sign * (end - s) > .01; s += sign * 2.35)
        {
            P p = r.at(s), q = r.at(s + sign * std::min(1.48, std::abs(end - s)));
            P u = (q - p).normalized(), v(-u.y(), u.x());
            for (float w : {-1.94f, 1.94f})
                b.line(here(p + v * w, .093), here(q + v * w, .093), .048, QColor("#5ed5ca"));
            if (int(s) % 3 == 0)
                for (float w : {-.49f, .49f})
                    b.line(here(p + v * w, .096), here(p + u * .53, .096), .066, QColor("#89e4da"));
        }
    };
    if (sim.edge >= 0)
        add(sim.edge, sim.s, sim.sign > 0 ? sim.map.edges[sim.edge].len : 0);
    int n = sim.endOfEdge();
    for (auto k : sim.route)
    {
        auto &r = sim.map.edges[k];
        bool f = n == r.a;
        add(k, f ? 0 : r.len, f ? r.len : 0);
        n = f ? r.b : r.a;
    }
    b.draw(*this);
}
void Scan::sample(const Engine &sim, int rays, int rings, bool cells, bool frusta)
{
    Batch b;
    count = 0;
    if (sim.stale())
    {
        b.draw(*this);
        return;
    }
    auto &p = sim.pose;
    if (sim.faults & Engine::Blind)
        rays /= 3;
    P oc = sim.map.edges[6].at(sim.map.edges[6].len * .5);
    QSet<int> occupied;
    for (int dir : {-1, 1})
    {
        double phi = qDegreesToRadians(p.heading + (dir > 0 ? p.joint : 0)) + (dir < 0 ? M_PI : 0);
        P axis(cos(phi), sin(phi)), normal(-axis.y(), axis.x());
        P start = P(p.x, p.z) + axis * (dir > 0 ? .96 : 5.04);
        float sensorY = dir > 0 ? 2.52 : 2.39;
        float z0 = Survey::deck(start.x()) + sensorY;
        for (int i = 0; i < rays; i++)
        {
            double az = phi + M_PI * (double(i) / rays - .5);
            if ((sim.faults & Engine::Blind) && i % 7 == 0)
                continue;
            P d(cos(az), sin(az));
            float range = 32;
            for (const auto &loop : sim.map.walls)
                for (int j = 1; j < loop.size(); j++)
                {
                    P a = loop[j - 1] - start, e = loop[j] - loop[j - 1];
                    float det = cross(d, e);
                    if (std::abs(det) < 1.e-6)
                        continue;
                    float t = cross(a, e) / det, u = cross(a, d) / det;
                    if (t > .03 && t < range && u >= 0 && u <= 1)
                        range = t;
                }
            float hit = 100;
            if (sim.faults & Engine::Rock)
            {
                auto delta = oc - start;
                float t = P::dotProduct(delta, d);
                float disc = 1.5 * 1.5 - (delta.lengthSquared() - t * t);
                if (disc >= 0 && t > 0)
                    hit = t - std::sqrt(disc);
            }
            float grade = (Survey::deck(start.x() + range * d.x()) - Survey::deck(start.x())) / range;
            for (int j = 0; j < rings; j++)
            {
                float slope = std::tan(-.584f + 1.23f * j / (rings - 1));
                float a = slope - grade;
                float t = std::min(range, a > 0 ? (5.95f - sensorY) / a : -sensorY / std::min(a, -.00001f));
                bool obstacle = hit < t && sensorY + hit * a < 2.76;
                if (obstacle)
                    t = hit;
                if (t >= 31.99 || t < .12)
                    continue;
                P q = start + t * d;
                float y = qBound(.062f, float(z0 + slope * t - Survey::deck(q.x())), 6.1f);
                auto m = here(q, y);
                float r = .027f + t * .0031f;
                QColor color = obstacle   ? QColor("#ff7248")
                               : y < .22  ? QColor("#356f91")
                               : y > 3.64 ? QColor("#99bfe8")
                                          : QColor("#58e3cf");
                auto w = QVector3D(-d.y(), 0, d.x()) * r;
                QVector3D up(0, r * 1.3, 0);
                b.tri(m - w - up, m + w - up, m + up, color);
                b.tri(m - w, m + w, m + QVector3D(d.x(), .14f, d.y()) * r * 2, color);
                count++;
                if (cells && y > .36 && y < 2.92)
                {
                    int X = qRound(q.x() * 2), Z = qRound(q.y() * 2), id = X * 1000 + Z;
                    if (!occupied.contains(id))
                    {
                        occupied.insert(id);
                        P ctr(.5f * X, .5f * Z);
                        b.line(here(ctr - P(.217, 0), .128), here(ctr + P(.217, 0), .128), .219,
                               obstacle ? QColor("#de6233") : QColor("#27616a"));
                    }
                }
            }
            if (i % qMax(1, rays / 14) == 0)
                b.line(here(start, .14), here(start + d * std::min(range, hit), .14), .012, QColor("#316575"));
        }
        if (frusta)
        {
            auto camera = here(start, 2.77);
            for (float side : {-1.f, 1.f})
                for (float y : {.38f, 4.52f})
                {
                    auto q = here(start + axis * 8 + normal * side * 4.65, y);
                    b.line(camera, q, .024, QColor("#e7b961"));
                    b.line(q, here(start + axis * 8, y), .024, QColor("#e7b961"));
                }
        }
        float u = sim.reading.confidence > .9 ? .34 : sim.reading.confidence > .1 ? 1.46 : 3.;
        for (int k = 0; k < 32; k++)
        {
            float a = k * .1963495;
            b.line(here(start + P(cos(a), sin(a)) * u, .163), here(start + P(cos(a + .197), sin(a + .197)) * u, .163),
                   .03, QColor("#ebb463"));
        }
    }
    b.draw(*this);
}
