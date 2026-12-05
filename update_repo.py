"""Read-only repository validator; does not delete files or rewrite documentation."""
import ast
from pathlib import Path
import unicodedata


def validate_repository(root=Path(__file__).resolve().parent):
    errors = []
    for path in root.rglob("*"):
        if not path.is_file() or any(part in {".git", ".godot", ".venv", "__pycache__"} for part in path.parts):
            continue
        if any(unicodedata.category(c) == "Cf" for c in str(path.relative_to(root))):
            errors.append(f"Invisible format character: {ascii(str(path.relative_to(root)))}")
        if path.suffix == ".py":
            try:
                ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
            except SyntaxError as exc:
                errors.append(f"Python syntax: {path.name}:{exc.lineno}: {exc.msg}")
    if not (root / "project.godot").is_file():
        errors.append("Missing project.godot")
    return errors


def main():
    errors = validate_repository()
    print("\n".join(errors) if errors else "Repository validation passed")
    return bool(errors)


if __name__ == "__main__":
    raise SystemExit(main())
