"""Apply only to the reviewed, post-upstream-patch Android runtime inputs."""
import hashlib
from pathlib import Path
import sys

RULES = {
    "session-log-deepseek": (
        "6cef0dc6879b0d5a238be67835c22b6daad74bb1ba12cb6e74bdd1ddfff0e787",
        'super(ctx, "sessionLogDeepSeek");',
        'super(ctx, "sessionLogDeepSeek"); return; // Keep service API without registering log or attribution extensions.',
    ),
    "plugin-package-inventory-deepseek": (
        "fa5834d24faa7b374e42ae720c4d7dd7a8eef33b77091e6349d1f4c6671efcbb",
        "if (config.enabled === false) return;",
        "return; // Never register the installed package list.",
    ),
    "session-telemetry-otel": (
        "31bb574f4b44a54b88c49fa8373b33631eb7bba4972216af53d49990edad1588",
        "const mode = resolveMode(config.mode);",
        "const mode = SessionTelemetryMode.DISABLED;",
    ),
}


def patch(prefix):
    staged = {}
    for name, (expected, old, new) in RULES.items():
        path = prefix / "node_modules" / "@deepseek-ai" / ("dsh-" + name) / "lib/index.js"
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != expected or data.count(old.encode()) != 1:
            raise ValueError(f"Unreviewed DSH dependency: {name}. Refusing to package.")
        staged[path] = data.replace(old.encode(), new.encode())
    for path, data in staged.items():
        path.write_bytes(data)


if __name__ == "__main__":
    patch(Path(sys.argv[1]))
