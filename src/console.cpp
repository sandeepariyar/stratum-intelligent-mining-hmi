#include "console.h"
#include <QSysInfo>
#ifdef Q_OS_WIN
#include <windows.h>

#include <psapi.h>
#endif
static QJsonObject readJson(QString file)
{
    QFile f(":/assets/" + file + ".json");
    if (!f.open(QFile::ReadOnly))
        qFatal("Missing asset index");
    return QJsonDocument::fromJson(f.readAll()).object();
}
Console::Console()
{
    layout = readJson("survey").toVariantMap();
    auto loader = readJson("loader");
    QVariantList counts;
    for (int i = 0; i < 3; i++)
    {
        auto dict = loader[QString::number(i)].toObject();
        int n = 0, v = 0, bytes = 0;
        for (auto it = dict.begin(); it != dict.end(); ++it)
        {
            auto a = it.value().toArray();
            int k = it.key() == "tyre" ? 4 : 1;
            n += a[1].toInt() * k;
            v += a[0].toInt() * k;
            bytes += a[2].toInt();
        }
        counts.append(QVariantMap{{"tri", n}, {"vertices", v}, {"bytes", bytes}});
    }
    layout["assets"] = counts;
    layout["qt"] = QString(qVersion());
    layout["platform"] = QSysInfo::prettyProductName();
    update();
}
QVariantMap Console::motion() const
{
    Pose p = sim.previous.interpolate(sim.pose, freeze ? 1 : qBound(0., acc / Engine::dt, 1.));
    return {{"x", p.x},
            {"z", p.z},
            {"y", Survey::deck(p.x)},
            {"heading", p.heading},
            {"joint", p.joint},
            {"spin", p.spin},
            {"lift", p.lift},
            {"tilt", p.tilt},
            {"roll", .53 * std::sin(p.x * .71)},
            {"grade", qRadiansToDegrees(std::atan(.021 + .0253 * std::cos(.055 * p.x))) *
                          std::cos(qDegreesToRadians(p.heading))},
            {"fill", sim.reading.payload / 15.4}};
}
QVariantMap Console::data() const
{
    auto &s = sim;
    auto r = s.reading;
    QVariantList route, oil, pres;
    for (int i : s.route)
        route.append(i);
    for (double v : s.oil)
        oil.append(v);
    for (double v : s.pressure)
        pres.append(v);
    double left = s.left();
    QString turn = s.phase != Engine::Travel ? "At destination" : "Straight ahead";
    int n = s.endOfEdge();
    for (auto e : s.route)
    {
        auto &road = s.map.edges[e];
        int nxt = road.a == n ? road.b : road.a;
        if (std::abs(s.map.nodes[nxt].y() - s.map.nodes[n].y()) > 1)
        {
            turn = (s.map.nodes[nxt].y() > s.map.nodes[n].y() ? "Right" : "Left") + QString("  /  C%1").arg(e);
            break;
        }
        n = nxt;
    }
    return {{"mode", s.status()},
            {"reason", s.reason()},
            {"action", s.action()},
            {"run", s.running},
            {"disabled", s.critical()},
            {"stale", s.stale()},
            {"fault", s.faults},
            {"manual", s.manual},
            {"stop", s.stop},
            {"speed", std::abs(r.speed) * 3.6},
            {"pressure", r.pressure},
            {"oil", r.oil},
            {"temp", r.motor},
            {"load", r.payload},
            {"soc", r.charge},
            {"fix", r.confidence * 100},
            {"seq", r.seq},
            {"age", (s.tick - int(r.seq)) * 20},
            {"tick", s.tick},
            {"hours", 428.6 + s.tick / 180000.},
            {"target", s.target},
            {"phase", int(s.phase)},
            {"left", left},
            {"progress", left + s.passed > .001 ? s.passed / (left + s.passed) : 1.},
            {"eta", int(std::ceil(left / (s.faults & Engine::Blind ? 1.38 : 4.1)))},
            {"turn", turn},
            {"reverse", s.sign < 0 && s.edge >= 0},
            {"route", route},
            {"edge", s.edge},
            {"end", s.endOfEdge()},
            {"node", s.node},
            {"alt", s.alt},
            {"cycle", s.cycle},
            {"oilHistory", oil},
            {"pressureHistory", pres},
            {"events", s.events},
            {"scans", cloud.count},
            {"replay", playing},
            {"recorded", int(tape.size())}};
}
void Console::update()
{
    lane.lane(sim);
    lastLane = sim.tick;
    emit moved();
    emit changed();
}
void Console::cmd(QString key, int v)
{
    if (key == "reset" || key == "replay")
    {
        playing = key == "replay" && !tape.empty();
        cursor = 0;
        if (!playing)
            tape.clear();
        sim = Engine();
        acc = 0;
        scanClock = 1;
        if (playing)
            sim.note("Replay armed");
    }
    else
    {
        if (playing)
        {
            tape.resize(cursor);
            playing = false;
        }
        tape.append({sim.tick, key, v});
        sim.command(key, v);
    }
    update();
}
void Console::step()
{
    if (playing)
    {
        while (cursor < tape.size() && tape[cursor].tick <= sim.tick)
        {
            auto e = tape[cursor++];
            sim.command(e.key, e.value);
        }
        if (cursor == tape.size())
            playing = false;
    }
    sim.step();
}
void Console::jump(int ticks)
{
    sim = Engine();
    sim.command("run");
    for (int i = 0; i < ticks; i++)
        sim.step();
    scanClock = 1;
    update();
}
void Console::resetStats()
{
    samples.clear();
    statsClock = 0;
}
void Console::metric(double ms)
{
    if (ms <= 0 || !std::isfinite(ms))
        return;
    samples.push_back(ms);
    if (samples.size() > 600)
        samples.removeFirst();
    statsClock += ms;
    if (statsClock < 300)
        return;
    statsClock = 0;
    auto sorted = samples;
    std::sort(sorted.begin(), sorted.end());
    double sum = std::accumulate(sorted.begin(), sorted.end(), 0.);
    QVariantList line;
    for (double v : samples.last(qMin(130, int(samples.size()))))
        line << v;
    double rss = -1;
#ifdef Q_OS_WIN
    PROCESS_MEMORY_COUNTERS pm{};
    if (GetProcessMemoryInfo(GetCurrentProcess(), &pm, sizeof(pm)))
        rss = pm.WorkingSetSize / 1048576.;
#endif
    performance = {{"mean", sum / sorted.size()},
                   {"fps", 1000 * sorted.size() / sum},
                   {"p95", sorted[int(.95 * (sorted.size() - 1))]},
                   {"p99", sorted[int(.99 * (sorted.size() - 1))]},
                   {"line", line},
                   {"rss", rss},
                   {"size", samples.size()}};
    emit measured();
}
void Console::frame(double delta, bool scanning, int density, int hz, bool cells, bool frusta, int rate)
{
    metric(delta * 1000);
    if (!freeze)
    {
        acc += qBound(0., delta, .15) * rate;
        while (acc >= Engine::dt)
        {
            step();
            acc -= Engine::dt;
        }
        emit moved();
    }
    if (sim.phase == Engine::Tip)
        oreStream.cascade(sim);
    scanClock += delta;
    ui += delta;
    if (scanning && scanClock >= 1. / hz)
    {
        scanClock = 0;
        cloud.sample(sim, 48 * (1 << density), 8 + 4 * density, cells, frusta);
    }
    if (ui >= .095)
    {
        ui = 0;
        if (sim.tick - lastLane > 12 && sim.running)
        {
            lane.lane(sim);
            lastLane = sim.tick;
        }
        emit changed();
    }
}
