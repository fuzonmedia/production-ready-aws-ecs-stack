#!/usr/bin/env python3
import sys


def migrate() -> None:
    print("Dummy migrate step complete. No real schema changes applied.")


def main() -> None:
    args = sys.argv[1:]
    if not args:
        print("Usage: python manage.py migrate")
        sys.exit(1)

    if args[0] == "migrate":
        migrate()
        return

    print(f"Unknown command: {args[0]}")
    sys.exit(1)


if __name__ == "__main__":
    main()
