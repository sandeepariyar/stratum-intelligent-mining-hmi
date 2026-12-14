#include "console.h"
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QTimer>

#ifndef Q_OS_WASM
static void proof(QQuickWindow *w, Console &io)
{
    struct Shot
    {
        QString name;
        int page, ticks, camera;
    };
    const QList<Shot> shots = {{"operations", 0, 744, 0},   {"loading", 0, 1599, 4},    {"planning", 1, 2120, 0},
                               {"perception", 2, 2030, 2},  {"twin", 3, 744, 0},        {"exploded", 3, 0, 0},
                               {"diagnostics", 4, 2440, 0}, {"validation", 5, 1020, 0}, {"cab", 0, 640, 3},
                               {"discharge", 0, 4245, 4},   {"link-loss", 0, 1200, 0},  {"compact", 0, 982, 0},
                               {"top", 0, 2190, 1},         {"light", 1, 930, 0},       {"turn", 0, 2880, 0},
                               {"haul", 0, 2521, 0},        {"bay", 0, 0, 0},           {"side", 3, 2912, 0}};
    auto t = new QTimer(w);
    auto i = std::make_shared<int>(-1);
    QObject::connect(t, &QTimer::timeout, w, [t, i, w, shots, &io] {
        if (*i >= 0)
        {
            auto im = w->grabWindow();
            auto path = shots[*i].name + ".png";
            if (!im.save(path))
                qCritical() << "Failed to save" << path;
            qInfo() << path << im.size() << io.sim.action() << io.sim.pose.x << io.sim.pose.z;
        }
        if (++*i == shots.size())
        {
            t->stop();
            QCoreApplication::quit();
            return;
        }
        auto shot = shots[*i];
        auto res = shot.name == "compact" ? QSize(1280, 800) : QSize(1920, 1080);
        w->resize(res / w->devicePixelRatio());
        w->setProperty("reduced", true);
        w->setProperty("page", shot.page);
        w->setProperty("camera", shot.camera);
        w->setProperty("part", shot.name == "exploded" ? 0 : -1);
        w->setProperty("explode", shot.name == "exploded");
        w->setProperty("xray", shot.name == "exploded");
        w->setProperty("light", shot.name == "light");
        w->setProperty("orbit", shot.name == "side" ? 105 : shot.page == 3 ? 56 : 58);
        w->setProperty("elevation", shot.name == "side" ? 9 : shot.page == 3 ? 15 : 19);
        w->setProperty("zoom", shot.page == 3 ? 1.02 : shot.camera == 4 ? .84 : 1.);
        io.jump(shot.ticks);
        if (shot.page == 4 || shot.name == "link-loss" || shot.page == 1)
        {
            io.cmd("fault", shot.page == 4 ? 0 : shot.page == 1 ? 3 : 2);
            for (int j = 0; j < 90; j++)
                io.sim.step();
            io.update();
        }
    });
    io.captureMode(true);
    t->start(850);
}
static void benchmark(QQuickWindow *w, Console &io, qint64 loadTime)
{
    auto args = QCoreApplication::arguments();
    int width = args.contains("--small") ? 1280 : 1920;
    w->resize(QSize(width, width == 1280 ? 800 : 1080) / w->devicePixelRatio());
    io.captureMode(true);
    io.jump(744);
    w->setProperty("reduced", true);
    auto timer = new QTimer(w);
    auto index = std::make_shared<int>(0);
    auto rows = std::make_shared<QJsonArray>();
    auto begin = std::make_shared<QElapsedTimer>();
    begin->start();
    auto stamps = std::make_shared<QList<double>>();
    auto mutex = std::make_shared<QMutex>();
    QObject::connect(
        w, &QQuickWindow::frameSwapped, w,
        [begin, stamps, mutex] {
            const double ms = begin->nsecsElapsed() / 1.e6;
            QMutexLocker lock(mutex.get());
            stamps->append(ms);
        },
        Qt::DirectConnection);
    QObject::connect(timer, &QTimer::timeout, w, [=, &io] {
        QMutexLocker lock(mutex.get());
        if (*index % 2 == 0)
        {
            io.jump(640);
            io.captureMode(false);
            stamps->clear();
            io.resetStats();
            timer->setTimerType(Qt::PreciseTimer);
            timer->start(5500);
        }
        else
        {
            QList<double> times;
            for (int n = 1; n < stamps->size(); n++)
                times.append(stamps->at(n) - stamps->at(n - 1));
            if (times.size() < 5)
            {
                qCritical() << "Too few frames";
                QCoreApplication::exit(2);
                return;
            }
            auto sorted = times;
            std::sort(sorted.begin(), sorted.end());
            auto row = QJsonObject::fromVariantMap(io.performance);
            row.remove("line");
            row.remove("size");
            double mean = std::accumulate(times.begin(), times.end(), 0.) / times.size();
            row["intervalsMs"] = QJsonArray::fromVariantList(QVariant::fromValue(times).toList());
            row["frames"] = int(times.size());
            row["mean"] = mean;
            row["fps"] = 1000 / mean;
            row["p95"] = sorted[int(.95 * (sorted.size() - 1))];
            row["p99"] = sorted[int(.99 * (sorted.size() - 1))];
            row["device"] = qEnvironmentVariable("STRATUM_BENCH_DEVICE", "Unspecified");
#ifdef QT_DEBUG
            row["build"] = "Debug";
#else
            row["build"]="Release";
#endif
            row["qt"] = qVersion();
            row["os"] = QSysInfo::prettyProductName();
            row["profile"] = *index / 2;
            row["startTick"]=640;
            row["endTick"]=io.sim.tick;
            row["lod"]=w->property("lod").toInt();
            io.captureMode(true);
            row["width"] = qRound(w->width() * w->devicePixelRatio());
            row["height"] = qRound(w->height() * w->devicePixelRatio());
            row["firstSwapMs"] = loadTime;
            row["quick3d"] = QJsonArray::fromVariantList(w->property("drawStats").toList());
            rows->append(row);
            qInfo() << "Frame interval" << *index / 2 << mean << row["p95"] << row["quick3d"];
            if (*index == 5)
            {
                QFile f(QString("bench-%1.json").arg(width));
                if (!f.open(QFile::WriteOnly))
                    qFatal("Cannot write benchmark");
                f.write(QJsonDocument(*rows).toJson());
                timer->stop();
                QCoreApplication::quit();
                return;
            }
            w->setProperty("quality", *index / 2 + 1);
            timer->start(1900);
        }
        ++*index;
    });
    timer->start(1800);
}
#endif
int main(int argc, char **argv)
{
    QElapsedTimer clock;
    clock.start();
    QGuiApplication app(argc, argv);
    qmlRegisterType<Surface>("Stratum", 1, 0, "Surface");
    Console sim;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("io", &sim);
    engine.rootContext()->setContextProperty("cloudGeometry", &sim.cloud);
    engine.rootContext()->setContextProperty("laneGeometry", &sim.lane);
    engine.rootContext()->setContextProperty("oreGeometry", &sim.oreStream);
    engine.load(QUrl("qrc:/ui/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 2;
#ifndef Q_OS_WASM
    auto win = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (app.arguments().contains("--proof") || app.arguments().contains("--benchmark"))
    {
        win->setFlags(Qt::Window | Qt::FramelessWindowHint);
        win->setPosition(0, 0);
        win->show();
    }
    if (app.arguments().contains("--capture"))
    {
        QTimer::singleShot(1900, [&]() {
            win->grabWindow().save("frame.png");
            app.quit();
        });
    }
    else if (app.arguments().contains("--endurance"))
    {
        win->setProperty("rate", 5);
        sim.cmd("run");
        auto timer = new QTimer(win);
        const int trials = app.arguments().contains("--repeat") ? 3 : 1;
        QObject::connect(timer, &QTimer::timeout, win, [&, trials, completed = 0]() mutable {
            qInfo() << "sample" << clock.elapsed() << sim.sim.tick << sim.sim.action()
                    << sim.performance.value("rss").toDouble() << sim.performance.value("p95").toDouble();
            if (clock.elapsed() > 90000 * trials) {
                app.exit(1);
                return;
            }
            if (sim.sim.phase != Engine::Done)
                return;
            if (sim.sim.cycles != 1) {
                app.exit(1);
                return;
            }
            if (++completed == trials) {
                app.exit(0);
                return;
            }
            sim.cmd("reset");
            sim.cmd("run");
        });
        timer->start(2000);
    }
    else if (app.arguments().contains("--proof"))
        proof(win, sim);
    else if (app.arguments().contains("--benchmark"))
        QObject::connect(
            win, &QQuickWindow::frameSwapped, win, [&] { benchmark(win, sim, clock.elapsed()); },
            Qt::ConnectionType(Qt::SingleShotConnection | Qt::QueuedConnection));
#endif
    return app.exec();
}
