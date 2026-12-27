import json
import os
import shlex
import shutil
import sys
from pathlib import Path

GCC_ONLY = {
    "-Werror",
    "-Wlogical-op",
    "-Wno-dangling-reference",
    "-Wno-literal-suffix",
    "-Wno-maybe-uninitialized",
    "-Wno-stringop-overflow",
    "-fno-semantic-interposition",
    "-march=native",
}

output, repo = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
build = repo / "Build/release"
if (build / "CMakeCache.txt").exists():
    sys.exit(f"{build} contient une vraie compilation")

flags = shlex.split((output / "nix-cflags").read_text())
includes = dict.fromkeys(path for flag, path in zip(flags, flags[1:]) if flag == "-isystem" and os.path.isdir(path))
extra = [f"-isystem {path}" for path in includes] + ["-Wno-unqualified-std-cast-call", "-Wno-unknown-warning-option"]

commands = (output / "compile_commands.json").read_text()
commands = json.loads(commands.replace("/build/source/build", str(build)).replace("/build/source", str(repo)))
for entry in commands:
    kept = [flag for flag in entry["command"].split(" ") if flag not in GCC_ONLY]
    entry["command"] = " ".join(kept).replace(" -c ", f" {' '.join(extra)} -c ", 1)

build.mkdir(parents=True, exist_ok=True)
for old in build.iterdir():
    if old.name == ".cache":
        continue
    shutil.rmtree(old) if old.is_dir() else old.unlink()

shutil.copytree(output / "generes", build, copy_function=shutil.copyfile, dirs_exist_ok=True)
for folder, _, _ in os.walk(build):
    os.chmod(folder, 0o755)
(build / "compile_commands.json").write_text(json.dumps(commands, indent=1))
