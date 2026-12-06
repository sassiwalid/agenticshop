import os

for name in sorted(os.listdir("Config")):
    path = os.path.join("Config", name)

    with open(path) as file:
        print(name, "|", file.read().strip())
