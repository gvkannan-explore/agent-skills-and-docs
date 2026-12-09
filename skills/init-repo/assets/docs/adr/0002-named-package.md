# The package is named {{PACKAGE}}, not src

The project's code lives in a package named `{{PACKAGE}}`, in a flat layout at the repository root, and every module runs from the root with `uv run python -m {{PACKAGE}}.<package>.<module>`. A top-level package named `src` would make imports read `from src.<package> import ...`, and installing the project would put a package called `src` into the environment, where it collides with any other project that does the same.
