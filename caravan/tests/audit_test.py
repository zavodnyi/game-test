"""Exercise the audit on deliberately inconsistent copies of a good run."""
import contextlib
import io
import sys
import tempfile
from pathlib import Path
from shutil import copyfile

from economy import audit_balance, audit_orders, audit_profiles, read, write


def verify_alarms(folder):
    with tempfile.TemporaryDirectory() as work:
        scratch = Path(work)
        for file in folder.glob("*.csv"):
            copyfile(file, scratch / file.name)

        def reject(name, audit, row, patch, message):
            file = scratch / name
            original = read(folder / name)
            patch(original[row])
            write(file, original)
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    audit()
            except SystemExit as exc:
                if message not in str(exc):
                    raise AssertionError(f"Unexpected alarm for {name}: {exc}") from exc
                print("Detected", message)
            else:
                raise AssertionError(f"Missed {message}")
            finally:
                copyfile(folder / name, file)

        def profiles():
            audit_profiles(scratch, "profiles")

        def increase_price(r):
            # Preserve the apparent cash flow, but charge one more than listed.
            for field in ("gold", "spent", "raw"):
                r[field] = str(int(r[field]) + 1)

        losses = read(folder / "profiles.csv")
        index = next(i for i, r in enumerate(losses) if r["stars"] == "0" and int(r["gold"]) > 0)
        reject("profiles.csv", profiles, 1, lambda r: r.update(bank="999999"), "wallet drift")
        reject("profiles.csv", profiles, 0, increase_price, "shop price mismatch")
        reject("profiles.csv", profiles, 0, lambda r: r.update(hull="6"), "chapter lock bypassed")
        reject("profiles.csv", profiles, index, lambda r: r.update(active="0", seconds_leg="0"),
               "failure payout or duplicate checkpoint")
        reject("orders.csv", lambda: audit_orders(scratch), -1,
               lambda r: r.update(stars="7"), "passive contract clear")
        reject("hold0.csv", lambda: audit_balance(scratch, read(folder / "economy.csv")[:57]),
               -1, lambda r: r.update(stars="7"), "hold won without retargeting")


if __name__ == "__main__":
    verify_alarms(Path(sys.argv[1]))
