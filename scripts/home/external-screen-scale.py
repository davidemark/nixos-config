# At login: every screen that is not the BenQ EX2780Q (a TV, a borrowed monitor) gets scale 1.25.
# niri cannot express "any screen but this one" in its config, so it is done here at runtime.
import json
import subprocess
import time

SCALE = "1.25"
OWN_SCREEN = ("benq", "bnq", "ex2780q")  # matched against make and model, any case


def others(outputs):
    for name, out in outputs.items():
        label = f"{out.get('make', '')} {out.get('model', '')}".lower()
        if not any(word in label for word in OWN_SCREEN):
            yield name


def main():
    for _ in range(10):  # at login the screen may not be listed yet
        result = subprocess.run(["niri", "msg", "--json", "outputs"], capture_output=True, text=True)
        outputs = json.loads(result.stdout) if result.returncode == 0 else {}
        if outputs:
            break
        time.sleep(1)
    for name in others(outputs):
        subprocess.run(["niri", "msg", "output", name, "scale", SCALE])


if __name__ == "__main__":
    main()
