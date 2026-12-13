#pragma once
#include "scanner.h"

class Console : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap data READ data NOTIFY changed)
    Q_PROPERTY(QVariantMap motion READ motion NOTIFY moved)
    Q_PROPERTY(QVariantMap survey READ survey CONSTANT)
    Q_PROPERTY(QVariantMap stats READ stats NOTIFY measured)
  public:
    Console();
    Engine sim;
    Scan cloud, lane, oreStream;
    QVariantMap data() const;
    QVariantMap motion() const;
    QVariantMap stats() const
    {
        return performance;
    }
    QVariantMap survey() const
    {
        return layout;
    }
    Q_INVOKABLE void cmd(QString key, int v = 0);
    Q_INVOKABLE void frame(double delta, bool scanning, int density, int hz, bool cells, bool frusta, int rate);
    Q_INVOKABLE void resetStats();
    Q_INVOKABLE void jump(int ticks);
    Q_INVOKABLE void captureMode(bool hold)
    {
        freeze = hold;
    }
    void update();
    void metric(double ms);
    QVariantMap performance, layout;
    QVector<double> samples;
    double acc = 0, scanClock = 1, ui = 0, statsClock = 0;
    bool freeze = false, playing = false;
    int cursor = 0, lastLane = -1;
    struct Event
    {
        int tick;
        QString key;
        int value;
    };
    QVector<Event> tape;
    void step();
  signals:
    void moved();
    void changed();
    void measured();
};
