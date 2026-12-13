#pragma once
#include <QVector2D>
#include <QVector3D>
#include <QtCore>
#include <array>
#include <cmath>

using P = QVector2D;
struct Road
{
    int a, b;
    QVector<P> path;
    double len = 0;
    P at(double station) const;
    double heading(double station) const;
};
struct Survey
{
    QVector<P> nodes;
    QVector<Road> edges;
    QVector<QVector<P>> walls;
    Survey();
    QList<int> search(int start, int end, int blocked, bool alternative) const;
    static double deck(double x)
    {
        return .021 * x + .46 * std::sin(.055 * x);
    }
};
struct Pose
{
    double x = -68, z = 0, heading = 0, joint = 0, spin = 0, lift = 4, tilt = 6;
    Pose interpolate(const Pose &other, double t) const;
};
struct Packet
{
    quint32 seq = 0;
    double speed = 0, pressure = 53, oil = 54, motor = 51, charge = 86, payload = 0, confidence = .994;
};
struct Transport
{
    virtual ~Transport() = default;
    virtual QByteArray encode(const Packet &) const = 0;
    virtual bool receive(QByteArray, Packet &) const = 0;
};
struct Loopback : Transport
{
    QByteArray encode(const Packet &) const override;
    bool receive(QByteArray, Packet &) const override;
};
class Engine
{
  public:
    enum Fault
    {
        Hot = 1,
        Blind = 2,
        Link = 4,
        Rock = 8,
        Lost = 16,
        Heavy = 32,
        Bad = 64
    };
    enum Phase
    {
        Travel,
        Position,
        Load,
        Hoist,
        Tip,
        Lower,
        Done
    };
    static constexpr double dt = .02;
    static constexpr int blockEdge = 6;
    Survey map;
    Loopback bus;
    Packet source, reading;
    Pose pose, previous;
    int tick = 0, faults = 0, target = 4, node = 0, edge = -1, sign = 1, cycles = 0;
    double s = 0, speed = 0, held = 0, passed = 0, tonnes = 0, manualLift = 4, manualTilt = 6;
    bool running = false, alt = false, cycle = true, manual = false, returning = false, stop = false;
    Phase phase = Travel;
    QList<int> route;
    QStringList events;
    QList<double> oil, pressure;
    Engine();
    double left() const;
    int endOfEdge() const;
    QString status() const;
    QString action() const;
    QString reason() const;
    bool stale() const
    {
        return (faults & (Link | Bad)) || tick > int(reading.seq) + 15;
    }
    bool critical() const
    {
        return stop || stale() || (faults & (Hot | Heavy | Lost));
    }
    void plan();
    void command(QString key, int v = 0);
    void step();
    void note(const QString &line);
    void poseOnRoad();
    void advance();
    void task();
};
