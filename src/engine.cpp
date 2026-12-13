#include "engine.h"
#include <queue>
constexpr double deg = 57.29577951308232;
P Road::at(double d) const
{
    for (int i = 1; i < path.size(); i++)
    {
        auto v = path[i] - path[i - 1];
        double l = v.length();
        if (d <= l)
            return path[i - 1] + v * float(std::max(0., d) / l);
        d -= l;
    }
    return path.last();
}
double Road::heading(double d) const
{
    if (d <= 0 || d >= len)
        return 0;
    auto delta = at(d + 1.25) - at(d - 1.25);
    return std::atan2(delta.y(), delta.x()) * std::min({1., d / 1.26, (len - d) / 1.26});
}
static P point(QJsonValue v)
{
    auto a = v.toArray();
    return P(a[0].toDouble(), a[1].toDouble());
}
Survey::Survey()
{
    QFile f(":/assets/survey.json");
    if (!f.open(QFile::ReadOnly))
        qFatal("Missing survey");
    auto data = QJsonDocument::fromJson(f.readAll()).object();
    for (auto p : data["nodes"].toArray())
        nodes << point(p);
    for (QJsonValue v : data["edges"].toArray())
    {
        Road r{v["a"].toInt(), v["b"].toInt()};
        for (auto p : v["path"].toArray())
        {
            auto q = point(p);
            if (!r.path.empty())
                r.len += (q - r.path.last()).length();
            r.path << q;
        }
        edges << r;
    }
    for (auto v : data["walls"].toArray())
    {
        QVector<P> loop;
        for (auto p : v.toArray())
            loop << point(p);
        walls.push_back(loop);
    }
}
QList<int> Survey::search(int start, int end, int blocked, bool alternative) const
{
    using Entry = std::pair<double, int>;
    std::priority_queue<Entry, std::vector<Entry>, std::greater<Entry>> q;
    QVector<double> cost(nodes.size(), 1.e9);
    QVector<int> parent(nodes.size(), -1);
    cost[start] = 0;
    q.push({0, start});
    while (!q.empty())
    {
        int u = q.top().second;
        q.pop();
        if (u == end)
            break;
        for (int i = 0; i < edges.size(); ++i)
        {
            auto &e = edges[i];
            if (i == blocked || i == 8 || (u != e.a && u != e.b))
                continue;
            int v = e.a == u ? e.b : e.a;
            double c = cost[u] + e.len * ((alternative && (i == 1 || (i == 6 && start != 0 && end != 0))) ? 5 : 1);
            if (c < cost[v])
            {
                cost[v] = c;
                parent[v] = i;
                q.push({c + (nodes[v] - nodes[end]).length(), v});
            }
        }
    }
    QList<int> result;
    for (int u = end; u != start;)
    {
        int i = parent[u];
        if (i < 0)
            return {};
        result.prepend(i);
        u = edges[i].a == u ? edges[i].b : edges[i].a;
    }
    return result;
}
Pose Pose::interpolate(const Pose &b, double t) const
{
    auto m = [t](double a, double b) { return a + (b - a) * t; };
    return {m(x, b.x),       m(z, b.z),       m(heading, b.heading), m(joint, b.joint),
            m(spin, b.spin), m(lift, b.lift), m(tilt, b.tilt)};
}
QByteArray Loopback::encode(const Packet &p) const
{
    QByteArray out;
    QDataStream d(&out, QIODevice::WriteOnly);
    d << quint16(0x5301) << p.seq << p.speed << p.pressure << p.oil << p.motor << p.charge << p.payload << p.confidence;
    return out;
}
bool Loopback::receive(QByteArray frame, Packet &dest) const
{
    Packet p;
    quint16 magic;
    QDataStream d(frame);
    d >> magic >> p.seq >> p.speed >> p.pressure >> p.oil >> p.motor >> p.charge >> p.payload >> p.confidence;
    auto ok = [](double x, double l, double h) { return std::isfinite(x) && x >= l && x <= h; };
    if (magic != 0x5301 || d.status() != QDataStream::Ok || !d.atEnd() || p.seq <= dest.seq || !ok(p.speed, -12, 12) ||
        !ok(p.pressure, 0, 500) || !ok(p.oil, -40, 170) || !ok(p.motor, -40, 210) || !ok(p.charge, 0, 100) ||
        !ok(p.payload, 0, 26) || !ok(p.confidence, 0, 1))
        return false;
    dest = p;
    return true;
}
Engine::Engine()
{
    plan();
    note("E16 online  /  local simulation");
}
int Engine::endOfEdge() const
{
    return edge < 0 ? node : (sign > 0 ? map.edges[edge].b : map.edges[edge].a);
}
double Engine::left() const
{
    double d = 0;
    for (int i : route)
        d += map.edges[i].len;
    if (edge >= 0)
        d += sign > 0 ? map.edges[edge].len - s : s;
    return d;
}
QString Engine::status() const
{
    if (faults & Link)
        return "Link lost";
    if (faults & Bad)
        return "Invalid data";
    if (stale())
        return "Data stale";
    if (stop || faults & Lost)
        return "Protective stop";
    if (faults & (Heavy | Hot))
        return "Fault";
    if (faults & Blind)
        return running ? "Degraded" : "Degraded / hold";
    if (manual)
        return "Manual sim";
    if (!running)
        return phase == Done ? "Complete" : "Paused";
    return "Autonomous";
}
QString Engine::reason() const
{
    if (faults & Link)
        return "Link interrupted  /  telemetry withheld";
    if (faults & Bad)
        return "Invalid frame  /  telemetry withheld";
    if (stale())
        return "Waiting for a fresh telemetry frame";
    if (faults & Lost)
        return "Localization lost  /  travel inhibited";
    if (faults & Hot)
        return "Hydraulic oil over temperature";
    if (faults & Heavy)
        return "Payload exceeds 16 t limit";
    if (stop)
        return "Simulation stopped  /  release to resume";
    if (faults & Blind)
        return "LiDAR degraded  /  reduced speed";
    if (faults & Rock)
        return "Crosscut C6 obstructed  /  route checked";
    return {};
}
QString Engine::action() const
{
    if (manual)
        return "Manual bucket";
    switch (phase)
    {
    case Travel:
        return sign < 0 && edge >= 0 ? "Reverse"
               : returning           ? "Return to face"
               : target == 4         ? "Approach face"
               : target == 7         ? "Haul to pass"
                                     : "Return to bay";
    case Position:
        return "Positioning";
    case Load:
        return "Loading ore";
    case Hoist:
        return "Raising bucket";
    case Tip:
        return "Discharging";
    case Lower:
        return "Lowering bucket";
    case Done:
        return "Task complete";
    }
    return {};
}
void Engine::note(const QString &line)
{
    int tm = tick / 50;
    events.prepend(QString("%1:%2   %3").arg(tm / 60, 2, 10, QChar('0')).arg(tm % 60, 2, 10, QChar('0')).arg(line));
    if (events.size() > 60)
        events.removeLast();
}
void Engine::plan()
{
    route = map.search(endOfEdge(), target, faults & Rock ? blockEdge : -1, alt);
    if (route.isEmpty() && endOfEdge() != target)
    {
        stop = true;
        running = false;
        note("No route");
    }
}
void Engine::command(QString key, int v)
{
    if (key == "fault" && v >= 0 && v < 7)
    {
        int bit = 1 << v;
        faults ^= bit;
        static QStringList names = {"Oil overheat",      "LiDAR degraded", "Link interruption", "C6 blocked",
                                    "Localization loss", "Payload high",   "Bad frame"};
        note(names[v] + ((faults & bit) ? "  /  injected" : "  /  cleared"));
        if (bit == Rock)
        {
            if ((faults & Rock) && edge == blockEdge)
            {
                if ((sign > 0 && s < map.edges[edge].len * .5) || (sign < 0 && s > map.edges[edge].len * .5))
                {
                    sign = -sign;
                    speed = 0;
                }
                if (std::abs(s - map.edges[edge].len * .5) < 6)
                    stop = true;
            }
            plan();
            note("A*  /  route updated");
        }
        if (bit == Hot)
            source.oil = (faults & Hot) ? 103 : 72;
        if (critical())
        {
            speed = 0;
            running = false;
            manualLift = pose.lift;
            manualTilt = pose.tilt;
        }
    }
    else if (key == "run" && !critical() && !manual)
    {
        if (phase == Done)
        {
            phase = Travel;
            returning = false;
            cycle = true;
            target = tonnes > 1 ? 7 : 4;
            passed = 0;
            plan();
        }
        running = !running;
        if (!running)
            speed = 0;
        note(running ? "Mission started" : "Mission paused");
    }
    else if (key == "stop")
    {
        stop = !stop;
        running = false;
        speed = 0;
        manualLift = pose.lift;
        manualTilt = pose.tilt;
        note(stop ? "Simulation stop" : "Stop released");
    }
    else if (key == "alt")
    {
        alt = !alt;
        plan();
        note(alt ? "West route preferred" : "Shortest path preferred");
    }
    else if (key == "manual" && (phase == Travel || phase == Done))
    {
        running = false;
        speed = 0;
        manual = !manual;
        manualLift = pose.lift;
        manualTilt = pose.tilt;
        note(manual ? "Manual bucket control" : "Automatic task selected");
    }
    else if (key == "lift" && manual && !critical())
        manualLift = qBound(0, v, 48);
    else if (key == "tilt" && manual && !critical())
        manualTilt = qBound(-38, v, 22);
    else if (key == "dest" && (v == 0 || v == 4 || v == 7 || v == 9) && (phase == Travel || phase == Done))
    {
        if ((v == 4 && tonnes > 1) || (v == 7 && tonnes <= 1))
        {
            note("Task incompatible with payload");
            return;
        }
        cycle = v == 9;
        target = cycle ? (tonnes > 1 ? 7 : 4) : v;
        running = false;
        manual = false;
        speed = 0;
        returning = false;
        phase = Travel;
        passed = 0;
        plan();
        note("Route selected");
    }
}
void Engine::poseOnRoad()
{
    auto &r = map.edges[edge];
    auto p = r.at(s);
    pose.x = p.x();
    pose.z = p.y();
    double theta = r.heading(s);
    double curvature = (r.heading(s + 1.95) - r.heading(s - 1.95)) / 3.9;
    double joint = 2 * std::atan(1.95 * curvature) * std::min({1., s / 2., (r.len - s) / 2.});
    pose.joint = qBound(-41., joint * deg, 41.);
    pose.heading = theta * deg - pose.joint * .5;
}
void Engine::advance()
{
    if (edge < 0)
    {
        if (route.empty())
        {
            phase = Position;
            held = speed = 0;
            note(action());
            return;
        }
        edge = route.takeFirst();
        auto &r = map.edges[edge];
        sign = node == r.a ? 1 : -1;
        s = sign > 0 ? 0 : r.len;
    }
    auto &r = map.edges[edge];
    double gap = sign > 0 ? r.len - s : s;
    bool brake = route.empty() || (map.edges[route.front()].a == endOfEdge() ? 1 : -1) != sign;
    double vmax = (faults & Blind) ? 1.45 : sign > 0 ? (tonnes > 1 ? 4.7 : 5.7) : 3.94;
    vmax /= 1. + std::abs(pose.joint) / 42.;
    if (brake)
        vmax = std::min(vmax, std::sqrt(3.2 * gap));
    speed += qBound(-1.7 * dt, vmax - speed, 1.16 * dt);
    double ds = std::min(gap, speed * dt);
    s += sign * ds;
    passed += ds;
    pose.spin -= ds * sign * deg / .916;
    poseOnRoad();
    if (gap <= ds + .00001)
    {
        node = endOfEdge();
        edge = -1;
        if (brake)
            speed = 0;
    }
}
void Engine::task()
{
    held += dt;
    auto ramp = [this](double t) {
        double u = qMin(held / t, 1.);
        return u * u * (3 - 2 * u);
    };
    auto next = [this](Phase p) {
        held = 0;
        phase = p;
        note(action());
    };
    switch (phase)
    {
    case Position:
        if (target == 4 && !returning)
        {
            pose.lift = 4 * (1 - ramp(1.5));
            pose.tilt = 6 * (1 - ramp(1.5));
        }
        if (held >= 1.5)
        {
            if (target == 0 || returning || (target == 7 && tonnes <= 0))
            {
                if (returning)
                    cycles++;
                next(Done);
                running = false;
            }
            else
                next(target == 4 ? Load : Hoist);
        }
        break;
    case Load:
        tonnes = 15.4 * ramp(3);
        pose.tilt = 17 * ramp(3) - 5 * ramp(4.5);
        pose.lift = 5 * ramp(4.5);
        if (held >= 4.5)
        {
            if (cycle)
            {
                target = 7;
                passed = 0;
                plan();
                next(Travel);
            }
            else
            {
                next(Done);
                running = false;
            }
        }
        break;
    case Hoist:
        pose.lift = 5 + 41 * ramp(4);
        pose.tilt = 12 - 7 * ramp(4);
        if (held >= 4)
            next(Tip);
        break;
    case Tip:
        pose.tilt = 5 - 47 * ramp(3);
        tonnes = 15.4 * (1 - ramp(3));
        if (held >= 3)
            next(Lower);
        break;
    case Lower:
        pose.lift = 46 - 42 * ramp(4);
        pose.tilt = -42 + 48 * ramp(3);
        if (held >= 4)
        {
            if (cycle)
            {
                target = 4;
                returning = true;
                passed = 0;
                plan();
                next(Travel);
            }
            else
            {
                next(Done);
                running = false;
            }
        }
        break;
    default:
        break;
    }
}
void Engine::step()
{
    tick++;
    previous = pose;
    if (!critical())
    {
        if (manual || (running && phase == Travel))
        {
            double a = manual ? manualLift : tonnes > 0 ? 5 : 4;
            double b = manual ? manualTilt : tonnes > 0 ? 12 : 6;
            pose.lift += qBound(-.26, a - pose.lift, .26);
            pose.tilt += qBound(-.4, b - pose.tilt, .4);
            pose.tilt = std::max(pose.tilt, -pose.lift * 1.14);
            if (running && !manual && std::abs(pose.lift - a) < .2 && std::abs(pose.tilt - b) < .2)
                advance();
        }
        else if (running && phase != Travel)
            task();
    }
    source.seq = tick;
    source.speed = speed * sign;
    source.payload = (faults & Heavy) ? 18.9 : tonnes;
    double hydraulic = std::abs(previous.lift - pose.lift) + .45 * std::abs(previous.tilt - pose.tilt);
    source.pressure += (52 + 6.6 * source.payload + hydraulic * 322 + speed * 3.1 - source.pressure) * .118;
    source.oil += ((faults & Hot ? 103. : 43. + source.pressure * .186) - source.oil) * dt * .085;
    source.motor += (44 + speed * (6 + source.payload * .18) - source.motor) * dt * .18;
    source.charge = qMax(0., source.charge - dt * (.002 + speed * .006 + hydraulic * .035));
    source.confidence = (faults & Lost) ? 0 : (faults & Blind) ? .684 : .996 - .00083 * std::abs(pose.joint);
    if (!(faults & Link))
    {
        auto frame = bus.encode(source);
        if (faults & Bad)
            frame.chop(3);
        bus.receive(frame, reading);
    }
    if (tick % 10 == 0 && !stale())
    {
        oil << reading.oil;
        pressure << reading.pressure;
        if (oil.size() > 150)
        {
            oil.removeFirst();
            pressure.removeFirst();
        }
    }
}
