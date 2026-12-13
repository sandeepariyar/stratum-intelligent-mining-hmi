from solid import *
import sys, pickle

stats = {}
for l, parts in enumerate(pickle.load(open(sys.argv[1], "rb"))):
    stats[l] = {name: save(name + str(l), data) for name, data in parts.items()}
(out / "loader.json").write_text(json.dumps(stats, indent=2))
print({k: np.sum(list(v.values()), axis=0).tolist() for k, v in stats.items()})
