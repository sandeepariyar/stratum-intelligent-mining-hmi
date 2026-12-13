#pragma once
#include "engine.h"
#include "mesh.h"
class Scan : public Surface
{
    Q_OBJECT
  public:
    using Surface::Surface;
    int count = 0;
    void sample(const Engine &sim, int rays, int rings, bool cells, bool frusta);
    void lane(const Engine &sim);
    void cascade(const Engine &sim);
};
