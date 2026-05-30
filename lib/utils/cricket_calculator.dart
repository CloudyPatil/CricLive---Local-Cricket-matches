import '../models/ball_model.dart';
import '../models/live_state_model.dart';

class CricketCalculator {
  static LiveState calculate(LiveState prev, BallInput ball) {
    // Deep copy
    final s = prev.copyWith();

    bool isLegal = ball.type != BallType.wide && ball.type != BallType.noBall;
    int totalRunsOnBall = ball.runs + ball.extraRuns;
    if (ball.type == BallType.wide) totalRunsOnBall += 1;
    if (ball.type == BallType.noBall) totalRunsOnBall += 1;

    // ── Total score
    s.totalRuns += totalRunsOnBall;

    // ── Legal ball tracking
    if (isLegal) {
      s.currentBall++;
      s.totalLegalBalls++;
      s.currentOverLegalBalls++;
    }

    // ── Batsman stats
    final striker = s.battingStats[s.strikerId]!;
    if (isLegal) striker.balls++;
    if (ball.type != BallType.bye && ball.type != BallType.legBye) {
      striker.runs += ball.runs;
      if (ball.runs == 4) striker.fours++;
      if (ball.runs == 6) striker.sixes++;
    }

    // ── Bowler stats
    final bowler = s.bowlingStats[s.bowlerId]!;
    if (isLegal) bowler.balls++;
    if (ball.type == BallType.wide) {
      bowler.wides++;
      bowler.runs += 1 + ball.extraRuns;
    } else if (ball.type == BallType.noBall) {
      bowler.noBalls++;
      bowler.runs += 1 + ball.runs;
    } else if (ball.type == BallType.bye || ball.type == BallType.legBye) {
      // byes not added to bowler
    } else {
      bowler.runs += ball.runs;
    }

    // ── Extras
    switch (ball.type) {
      case BallType.wide:
        s.extrasWide += 1 + ball.extraRuns;
        s.extrasTotal += 1 + ball.extraRuns;
        break;
      case BallType.noBall:
        s.extrasNoBall += 1;
        s.extrasTotal += 1;
        if (ball.runs > 0 &&
            ball.type != BallType.bye &&
            ball.type != BallType.legBye) {
          // runs go to batsman already handled
        }
        break;
      case BallType.bye:
        s.extrasBye += ball.runs;
        s.extrasTotal += ball.runs;
        break;
      case BallType.legBye:
        s.extrasLegBye += ball.runs;
        s.extrasTotal += ball.runs;
        break;
      default:
        break;
    }

    // ── This over display
    s.currentOverBalls.add(_label(ball));
    s.currentOverRuns += totalRunsOnBall;

    // ── Wicket
    if (ball.isWicket) {
      s.totalWickets++;
      striker.isOut = true;
      striker.dismissalInfo = _dismissalText(ball);
      if (ball.wicketType != WicketType.runOut) {
        bowler.wickets++;
      }
      s.fallOfWickets.add(FallOfWicket(
        wicketNo: s.totalWickets,
        score: s.totalRuns,
        over: '${s.currentOver}.${s.currentBall}',
        playerName: striker.name,
        dismissal: ball.wicketType?.name ?? '',
      ));
      s.partnershipRuns = 0;
      s.partnershipBalls = 0;
    }

    // ── Partnership
    s.partnershipRuns += ball.runs;
    if (isLegal) s.partnershipBalls++;

    // ── Strike rotation
    bool endOfOver = isLegal && s.currentBall == 6;
    bool oddRuns = totalRunsOnBall % 2 == 1;
    if (oddRuns) _swapStrike(s);
    if (endOfOver) _swapStrike(s);

    // ── End of over
    if (endOfOver) {
      // Check maiden
      if (s.currentOverRuns == 0) bowler.maidens++;
      s.currentOver++;
      s.currentBall = 0;
      s.currentOverBalls = [];
      s.currentOverRuns = 0;
      s.currentOverLegalBalls = 0;
      s.needsNewBowler = true;
    }

    // ── New batsman after wicket
    if (ball.isWicket && ball.newBatsmanId != null) {
      if (ball.dismissedPlayerId == s.strikerId) {
        s.strikerId = ball.newBatsmanId!;
        s.strikerName =
            s.battingStats[ball.newBatsmanId]?.name ?? 'Unknown';
      } else {
        s.nonStrikerId = ball.newBatsmanId!;
        s.nonStrikerName =
            s.battingStats[ball.newBatsmanId]?.name ?? 'Unknown';
      }
    }

    // ── CRR / RRR
    double oversFloat =
        s.currentOver + (s.currentBall / 6.0);
    s.crr = oversFloat > 0 ? s.totalRuns / oversFloat : 0;

    if (s.target != null) {
      s.runsNeeded = s.target! - s.totalRuns;
      s.ballsRemaining = (s.totalOvers * 6) - s.totalLegalBalls;
      s.rrr = (s.ballsRemaining! > 0)
          ? (s.runsNeeded! / s.ballsRemaining!) * 6
          : 0;
    }

    // ── Check innings complete
    bool allOut = s.totalWickets >= s.maxWickets;
    bool oversComplete = s.currentOver >= s.totalOvers;
    bool targetReached = s.target != null && s.totalRuns > s.target!;

    if (allOut || oversComplete || targetReached) {
      s.inningsComplete = true;
      s.status = s.currentInnings == 2 ? 'completed' : 'live';
    }

    // ── Commentary
    s.lastBallText = _commentary(ball, s);

    return s;
  }

  static void _swapStrike(LiveState s) {
    final tempId = s.strikerId;
    final tempName = s.strikerName;
    s.strikerId = s.nonStrikerId;
    s.strikerName = s.nonStrikerName;
    s.nonStrikerId = tempId;
    s.nonStrikerName = tempName;
  }

  static String _label(BallInput b) {
    if (b.isWicket) return 'W';
    switch (b.type) {
      case BallType.wide:
        return 'Wd';
      case BallType.noBall:
        return 'Nb';
      default:
        return b.runs == 0 ? '·' : b.runs.toString();
    }
  }

  static String _dismissalText(BallInput b) {
    switch (b.wicketType) {
      case WicketType.caught:
        return 'c ${b.fielderName ?? ""} b ';
      case WicketType.bowled:
        return 'b ';
      case WicketType.runOut:
        return 'run out';
      case WicketType.stumped:
        return 'st ';
      case WicketType.lbw:
        return 'lbw b ';
      default:
        return b.wicketType?.name ?? '';
    }
  }

  static String _commentary(BallInput b, LiveState s) {
    if (b.isWicket) return '🎯 OUT! ${s.battingStats[s.strikerId]?.name ?? ""} dismissed!';
    if (b.runs == 6) return '💥 SIX!';
    if (b.runs == 4) return '🏏 FOUR!';
    if (b.type == BallType.wide) return '↔ Wide!';
    if (b.type == BallType.noBall) return '⚠ No Ball!';
    if (b.runs == 0) return '● Dot ball';
    return '${b.runs} run${b.runs > 1 ? "s" : ""}';
  }
}