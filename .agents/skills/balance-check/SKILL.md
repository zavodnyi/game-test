---
name: balance-check
description: "Find balance outliers, broken progressions, degenerate strategies, economy imbalances in formulas and data. 'Check game balance'."
---

> Adapted from Donchitos/Claude-Code-Game-Studios for Codex. See LICENSE. No external hooks or agent dependencies.

# Проверка баланса каравана

Выбери систему по вопросу игрока. Для общей проверки сравни боевой урон, риск груза и темп улучшений. Найди фактические параметры в проекте, сравни их с целями дизайна, если цели есть. Укажи источник, версию и выборку. Отмечай отсутствие данных. Не подменяй поведение человека симуляцией.

Для одинаковых маршрутов и начальных условий сравни прохождение без рекламы с просмотром по желанию. Проверь, что отказ, обрыв и повторный сигнал от SDK не меняют базовую награду. Приведи один расчёт, который можно повторить. Для изменений повтори сравнение на том же наборе маршрутов.

**Combat balance:**
- Calculate DPS for all weapons/abilities at each power tier
- Check time-to-kill at each tier
- Identify any options that dominate all others (strictly better)
- Check if defensive options can create unkillable states
- Verify damage type/resistance interactions are balanced

**Economy balance:**
- Map all resource faucets and sinks with flow rates
- Project resource accumulation over time
- Check for infinite resource loops
- Verify gold sinks scale with gold generation
- Check if any items are never worth purchasing

**Progression balance:**
- Plot the XP curve and power curve
- Check for dead zones (no meaningful progression for too long)
- Check for power spikes (sudden jumps in capability)
- Verify content gates align with expected player power
- Check if skip/grind strategies break intended pacing

**Loot balance:**
- Calculate expected time to acquire each rarity tier
- Check pity timer math
- Verify no loot is strictly useless at any stage
- Check inventory pressure vs acquisition rate

---
```
## Balance Check: [System Name]

### Data Sources Analyzed
- [List of files read]

### Health Summary: [NOT ASSESSED / HEALTHY / CONCERNS / CRITICAL ISSUES]

### Outliers Detected
| Item/Value | Expected Range | Actual | Issue |
|-----------|---------------|--------|-------|

### Degenerate Strategies Found
- [Strategy description and why it is problematic]

### Progression Analysis
[Graph description or table showing progression curve health]

### Recommendations
| Priority | Issue | Suggested Fix | Impact |
|----------|-------|--------------|--------|

### Values That Need Attention
[Specific values with suggested adjustments and rationale]
```
