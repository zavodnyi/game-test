"""Audit the actual Godot progression logs. Run from caravan/ after measure.sh."""
import csv
import sys
from collections import defaultdict
from pathlib import Path
from statistics import median


def require(ok, message):
    if not ok:
        raise SystemExit("FAIL " + message)


def read(path):
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def write(path, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        out = csv.DictWriter(stream, fieldnames=rows[0], lineterminator="\n")
        out.writeheader()
        out.writerows(rows)


def group(rows, key):
    groups = defaultdict(list)
    for row in rows:
        groups[row[key]].append(row)
    return groups


def med(rows, key):
    return round(median(float(r[key]) for r in rows), 1)


def total(rows, key):
    return sum(int(r[key]) for r in rows)


def arrived(r):
    return bool(int(r["stars"]) & 1)


def audit_profiles(folder, scenario):
    rows = read(folder / (scenario + ".csv"))
    profiles = group(rows, "profile")
    require(len(profiles) == 12, f"{scenario} sample")
    times, story_times, banks, end_story = [], [], [], []
    ordered = []
    # Spending is calculated independently of the in-game wallet.
    for profile, attempts in profiles.items():
        prev, counts, cleared, order = 0, [0, 0, 0], set(), []
        elapsed = 0
        for r in attempts:
            job = r["id"]
            tag = f"{scenario} profile {profile} stage {r['stage']} try {r['attempt']}"
            require(job not in cleared, tag + " replayed clear")
            gold, bank, first, ad, spent = (int(r[k]) for k in ("gold", "bank", "first", "video", "spent"))
            require(min(gold, bank, first, ad, spent) >= 0, tag + " negative balance")
            require(prev + gold + ad - spent == bank, tag + " wallet drift")
            prev = bank
            elapsed += float(r["seconds"])
            levels = [int(r[k]) for k in ("hull", "gun_level", "sun")]
            require(all(old <= new <= 5 for old, new in zip(counts, levels)), tag + " upgrades")
            require(max(levels)-min(levels) <= 1, tag + " purchase rotation")
            r["start_levels"] = sum(counts)
            r["levels"] = sum(levels)
            r["elapsed"] = elapsed
            counts = levels
            if arrived(r):
                cleared.add(job)
                order.append(job)
                require(first > 0 and gold == int(r["raw"]) + first, tag + " clear payout")
                require(ad == (min(150, gold // 2) if scenario == "video" else 0), tag + " video")
            else:
                cap = int((float(r["seconds_leg"]) + .001) * 70 / 60)
                low = int((float(r["seconds_leg"]) - .001) * 70 / 60)
                require(gold >= min(low, int(r["active"]) // 2), tag + " missing salvage")
                require(first == ad == 0 and gold <= cap and gold <= int(r["active"]) // 2,
                        tag + " failure payout or duplicate checkpoint")
            if r["mode"] == "story" and arrived(r) and r["stage"] == "24":
                end_story.append(sum(counts))
        require(len(cleared) == 38, f"{scenario} {profile} incomplete")
        if not ordered:
            ordered = order
        require(ordered == order, f"{scenario} route mismatch")
        times.append(elapsed)
        story_times.append(sum(float(r["seconds"]) for r in attempts if r["mode"] == "story"))
        costs = [0,270,910,2060,4160,7860]
        used = sum(costs[n] for n in counts) + (1550 if scenario == "sakura" else 0)
        require(used == total(attempts, "spent"), f"{scenario} unexpected shop total")
        banks.append(prev)
    by_stage = group(rows, "id")
    report = []
    for job in ordered:
        batch = by_stage[job]
        first = [r for r in batch if r["attempt"] == "1"]
        wins = [r for r in batch if arrived(r)]
        losses = [r for r in batch if not arrived(r)]
        stage = wins[0]
        require(len(first) == len(wins) == 12, f"{scenario} stage {job} incomplete")
        require(len({r['first'] for r in wins}) == 1, f"{scenario} first payout {job}")
        require(sum(map(arrived, first)) >= 3, f"{scenario} {stage['title']} difficulty spike")
        if stage["mode"] == "story" and scenario == "profiles":
            # Economy alarms for both early saturation and unaffordable missions.
            avg = med(first, "start_levels") / 3
            require(abs(avg - int(stage["tier"])) <= 1.5, f"{stage['title']} income out of band")
            require(int(stage["stage"]) >= 22 or avg < 5, "maxed before late game")
        report.append(dict(
            scenario=scenario, stage=stage["stage"], job=job, name=stage["title"], mode=stage["mode"],
            tier=stage["tier"], upgrades_before=med(first, "start_levels"), first_try=sum(map(arrived, first)),
            retries=len(losses), first_bonus=stage["first"], win_median=med(wins, "gold"),
            loss_median=med(losses, "gold") if losses else "", videos=total(batch, "video"),
            spent=total(batch, "spent"), wallet_median=med(wins, "bank"), upgrades_after=med(wins, "levels"),
            seconds_to_clear=med(wins, "elapsed")))
    require(median(end_story) >= 11, f"{scenario} insufficient progression")
    print(scenario, "runs", len(rows), "seconds min/median/max", round(min(times)), round(median(times)), round(max(times)),
          "story", round(median(story_times)), "story upgrades", median(end_story), "bank", median(banks))
    return report


def audit_balance(folder, stages):
    matrix = {}
    for mode in ("precise", "alt", "mixed", "max", "slow", "zero", "spam", "hold"):
        rows = [r for gun in range(3) for r in read(folder / f"{mode}{gun}.csv")]
        matrix[mode] = group(rows, "job")
        wins = sum(map(arrived, rows))
        print(mode, "wins", wins, "/", len(rows), "perfect", sum(r["stars"] == "7" for r in rows))
        if mode in ("hold", "spam"):
            require(wins == 0, mode + " won without retargeting")
        if mode == "precise":
            t = sum(int(r["time"]) for r in rows) / 9
            require(6900 <= t <= 7800, f"campaign duration {t}")
            require(wins == len(rows), "precise pilot lost a mission")
    report = []
    for s in stages:
        job = s["job"]
        row = dict(stage=s["stage"], job=job, name=s["name"], tier=s["tier"])
        for mode, groups in matrix.items():
            batch = groups[job]
            expected = 18 if mode in ("mixed", "max", "slow", "zero") else 9
            if s["mode"] == "trial" and mode in ("max", "slow", "zero", "alt"):
                expected = 0
            require(len(batch) == expected, f"sample {mode} job {job}")
            row[mode] = sum(map(arrived, batch)) if batch else ""
            if mode == "precise":
                row["seconds"] = med(batch, "time")
                row["perfect"] = sum(r["stars"] == "7" for r in batch)
                require(row["perfect"], f"three stars unreachable {job}")
            if mode == "mixed":
                for gun in range(3):
                    row[f"gun{gun}"] = sum(arrived(r) and int(r["gun"]) == gun for r in batch)
        report.append(row)
    # Compare like-for-like: contract and fixed-kit trial results do not
    # depend on owned upgrades. Late bosses still need active decisions.
    late = [row for row in report if row["stage"].isdigit() and int(row["stage"]) >= 13]
    require(sum(s["max"] for s in late) > sum(s["zero"] for s in late), "upgrades provide no advantage")
    require(sum(s["slow"] for s in late) < .85 * 18 * len(late), "slow aiming bypasses the final chapter")
    return report


if __name__ == "__main__":
    root = Path(sys.argv[1])
    stages = []
    for label in ("profiles", "sakura", "video"):
        stages.extend(audit_profiles(root, label))
    write(root / "economy.csv", stages)
    write(root / "balance.csv", audit_balance(root, stages[:38]))
    print("ECONOMY_OK")
