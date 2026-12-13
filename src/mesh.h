#pragma once
#include <QColor>
#include <QFile>
#include <QVector3D>
#include <QtQuick3D/QQuick3DGeometry>
#include <cstring>

struct Vertex
{
    float x, y, z, nx, ny, nz, r, g, b, a;
    static Vertex point(QVector3D p, QColor c)
    {
        return {p.x(), p.y(), p.z(), 0, 1, 0, c.redF(), c.greenF(), c.blueF(), 1};
    }
};
class Surface : public QQuick3DGeometry
{
    Q_OBJECT
    Q_PROPERTY(QString asset READ asset WRITE read NOTIFY assetChanged)
    QString name;

  public:
    using QQuick3DGeometry::QQuick3DGeometry;
    QString asset() const
    {
        return name;
    }
    void read(const QString &path)
    {
        if (name == path)
            return;
        name = path;
        QFile f(":/assets/" + name + ".bin");
        if (!f.open(QIODevice::ReadOnly))
        {
            qWarning() << "Missing" << name;
            return;
        }
        auto raw = qUncompress(f.readAll());
        quint32 nv = 0, ni = 0;
        if (raw.size() < 8)
            return;
        memcpy(&nv, raw.constData(), 4);
        memcpy(&ni, raw.constData() + 4, 4);
        if (8 + 20ull * nv + 4ull * ni != quint64(raw.size()))
            return;
        QByteArray data(nv * sizeof(Vertex), Qt::Uninitialized);
        auto dst = reinterpret_cast<Vertex *>(data.data());
        QVector3D lo(1e4, 1e4, 1e4), hi = -lo;
        for (quint32 i = 0; i < nv; ++i)
        {
            auto p = raw.constData() + 8 + 20 * i;
            auto n = reinterpret_cast<const qint8 *>(p + 12);
            auto c = reinterpret_cast<const quint8 *>(p + 16);
            auto &v = dst[i];
            memcpy(&v, p, 12);
            v.nx = n[0] / 127.f;
            v.ny = n[1] / 127.f;
            v.nz = n[2] / 127.f;
            v.r = c[0] / 255.f;
            v.g = c[1] / 255.f;
            v.b = c[2] / 255.f;
            v.a = c[3] / 255.f;
            lo = QVector3D(qMin(v.x, lo.x()), qMin(v.y, lo.y()), qMin(v.z, lo.z()));
            hi = QVector3D(qMax(v.x, hi.x()), qMax(v.y, hi.y()), qMax(v.z, hi.z()));
        }
        upload(data, raw.mid(8 + nv * 20), lo, hi);
        emit assetChanged();
    }
    void upload(QByteArray data, QByteArray indices, QVector3D lo, QVector3D hi,
                PrimitiveType type = PrimitiveType::Triangles)
    {
        clear();
        setStride(sizeof(Vertex));
        setVertexData(data);
        using A = Attribute;
        addAttribute(A::PositionSemantic, 0, A::F32Type);
        addAttribute(A::NormalSemantic, 12, A::F32Type);
        addAttribute(A::ColorSemantic, 24, A::F32Type);
        if (!indices.isEmpty())
        {
            setIndexData(indices);
            addAttribute(A::IndexSemantic, 0, A::U32Type);
        }
        setBounds(lo, hi);
        setPrimitiveType(type);
        update();
    }
  signals:
    void assetChanged();
};
