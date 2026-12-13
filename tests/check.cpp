#include "console.h"
#include <QGuiApplication>
#include <iostream>
#define CHECK(e)                                                                                                       \
    do                                                                                                                 \
    {                                                                                                                  \
        if (!(e))                                                                                                      \
        {                                                                                                              \
            qCritical() << __LINE__ << #e;                                                                             \
            return 1;                                                                                                  \
        }                                                                                                              \
    } while (0)
int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    Engine e;
    CHECK(e.map.search(4, 7, -1, false).contains(6));
    CHECK(!e.map.search(4, 7, 6, false).contains(6));
    CHECK(e.map.search(4, 8, -1, false).empty());
    CHECK(e.map.search(0, 4, -1, true) != e.map.search(0, 4, -1, false));
    Packet p;
    p.seq = 1;
    CHECK(e.bus.receive(e.bus.encode(p), e.reading));
    CHECK(!e.bus.receive(e.bus.encode(p), e.reading));
    p.seq++;
    p.motor = NAN;
    CHECK(!e.bus.receive(e.bus.encode(p), e.reading));
    for (bool block : {false, true})
    {
        Engine a, b;
        a.command("run");
        b.command("run");
        bool reversed = false, full = false, tip = false;
        for (int i = 0; i < 20000 && a.running; ++i)
        {
            if (block && i == 1500)
            {
                a.command("fault", 3);
                b.command("fault", 3);
            }
            a.step();
            b.step();
            CHECK(a.pose.x == b.pose.x && a.pose.joint == b.pose.joint);
            CHECK(std::hypot(a.pose.x - a.previous.x, a.pose.z - a.previous.z) < .13);
            CHECK(std::abs(a.pose.joint) <= 41.01);
            CHECK(!block || a.edge != 6);
            reversed |= a.source.speed < 0;
            full |= a.tonnes > 15;
            tip |= a.pose.tilt < -39;
        }
        CHECK(a.cycles == 1 && a.node == 4 && a.tonnes == 0 && reversed && full && tip);
        std::cout << (block ? "Bypass" : "Normal") << " cycle " << a.tick * .02 << " s\n";
    }
    for (int i : {0, 2, 4, 5, 6})
    {
        Engine t;
        t.command("run");
        for (int k = 0; k < 200; k++)
            t.step();
        auto x = t.pose.x;
        t.command("fault", i);
        for (int k = 0; k < 50; k++)
            t.step();
        CHECK(t.critical() && !t.running && t.pose.x == x);
        t.command("fault", i);
        t.step();
        CHECK(!t.critical() && !t.running);
    }
    Engine m;
    m.command("manual");
    m.command("lift", 46);
    m.command("tilt", -36);
    for (int i = 0; i < 230; ++i)
        m.step();
    CHECK(m.pose.lift == 46 && m.pose.tilt == -36);
    m.command("stop");
    m.command("lift", 0);
    m.step();
    CHECK(m.pose.lift == 46);
    m.command("stop");
    m.step();
    CHECK(m.pose.lift == 46);
    Engine o;
    o.command("run");
    o.command("fault", 1);
    for (int i = 0; i < 300; i++)
        o.step();
    CHECK(o.speed <= 1.46);
    o.command("run");
    CHECK(!o.running);
    Engine load;
    load.command("dest", 7);
    CHECK(load.target == 4);
    load.command("dest", 4);
    load.command("run");
    for (int i = 0; i < 3000; i++)
        load.step();
    CHECK(load.tonnes > 15 && load.phase == Engine::Done);
    load.command("dest", 4);
    CHECK(load.phase == Engine::Done);
    load.command("dest", 7);
    CHECK(load.target == 7);
    Console c;
    for (int i = 0; i < 110; ++i)
        c.step();
    c.cmd("run");
    for (int i = 0; i < 200; ++i)
        c.step();
    c.cmd("fault", 1);
    for (int i = 0; i < 150; ++i)
        c.step();
    auto before = c.sim.pose.x;
    auto frame = c.sim.reading;
    c.cmd("replay");
    for (int i = 0; i < 460; ++i)
        c.step();
    CHECK(c.sim.pose.x == before && c.sim.reading.charge == frame.charge && c.sim.reading.seq == frame.seq);
    c.cloud.sample(c.sim, 96, 12, true, true);
    int reduced = c.cloud.count;
    c.cmd("fault", 1);
    c.cloud.sample(c.sim, 96, 12, true, true);
    CHECK(c.cloud.count > reduced && reduced > 0);
    c.cmd("fault", 2);
    c.cloud.sample(c.sim, 96, 12, true, true);
    CHECK(c.cloud.count == 0);
    c.jump(4245);
    CHECK(c.sim.phase == Engine::Tip);
    c.oreStream.cascade(c.sim);
    CHECK(c.oreStream.vertexData().size() > 0);
    std::cout << "Replay, point budget, stale suppression and discharge geometry passed.\n";
    std::cout << "Telemetry, routing, kinematics, cycle, repeatability, fault and hold checks passed.\n";
}
