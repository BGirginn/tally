class DailyGoal {
  const DailyGoal(this.targetHundredths);

  final int targetHundredths;

  bool isReached(BigInt dailyTotal) =>
      dailyTotal >= BigInt.from(targetHundredths);

  double progressFor(BigInt dailyTotal) =>
      isReached(dailyTotal) ? 1 : dailyTotal.toDouble() / targetHundredths;
}
