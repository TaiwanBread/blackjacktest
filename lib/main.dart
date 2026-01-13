import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const BlackjackApp());
}

class BlackjackApp extends StatelessWidget {
  const BlackjackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const BlackjackPage(),
    );
  }
}

/* ================= 撲克牌 ================= */

class PlayingCard {
  final String suit;
  final String rank;

  PlayingCard(this.suit, this.rank);

  int get value {
    if (rank == 'A') return 11;
    if (['J', 'Q', 'K'].contains(rank)) return 10;
    return int.parse(rank);
  }

  @override
  String toString() => '$suit$rank';
}

/* ================= 主畫面 ================= */

class BlackjackPage extends StatefulWidget {
  const BlackjackPage({super.key});

  @override
  State<BlackjackPage> createState() => _BlackjackPageState();
}

class _BlackjackPageState extends State<BlackjackPage> {
  late List<PlayingCard> deck;
  List<PlayingCard> playerHand = [];
  List<PlayingCard> dealerHand = [];

  bool hideDealerCard = true;
  String gameStatus = '點擊開始';

  @override
  void initState() {
    super.initState();
    resetGame();
  }

  /* ---------- 建立牌組（4 副） ---------- */

  List<PlayingCard> buildDeck() {
    final suits = ['♠', '♥', '♦', '♣'];
    final ranks = ['A','2','3','4','5','6','7','8','9','10','J','Q','K'];

    List<PlayingCard> d = [];
    for (int i = 0; i < 4; i++) {
      for (var s in suits) {
        for (var r in ranks) {
          d.add(PlayingCard(s, r));
        }
      }
    }
    d.shuffle(Random());
    return d;
  }

  int handValue(List<PlayingCard> hand) {
    int total = 0;
    int aces = 0;

    for (var c in hand) {
      total += c.value;
      if (c.rank == 'A') aces++;
    }

    while (total > 21 && aces > 0) {
      total -= 10;
      aces--;
    }
    return total;
  }

  /* ================= 遊戲流程 ================= */

  void resetGame() {
    setState(() {
      deck = buildDeck();
      playerHand.clear();
      dealerHand.clear();
      hideDealerCard = true;
      gameStatus = '點擊開始';
    });
  }

  void startGame() {
    setState(() {
      playerHand.clear();
      dealerHand.clear();
      hideDealerCard = true;

      playerHand.add(deck.removeLast());
      dealerHand.add(deck.removeLast());
      playerHand.add(deck.removeLast());
      dealerHand.add(deck.removeLast());

      // 只有「玩家」開局 21 才立即勝
      if (handValue(playerHand) == 21) {
        hideDealerCard = false;
        gameStatus = 'Blackjack！玩家勝';
      } else {
        gameStatus = '你的回合';
      }
    });
  }

  void playerHit() {
    if (gameStatus != '你的回合') return;

    setState(() {
      playerHand.add(deck.removeLast());
      if (handValue(playerHand) > 21) {
        hideDealerCard = false;
        gameStatus = '玩家爆牌！莊家勝';
      }
    });
  }

  Future<void> playerStand() async {
    if (gameStatus != '你的回合') return;

    setState(() {
      hideDealerCard = false;
      gameStatus = '莊家補牌中...';
    });

    await dealerDrawWithDelay();

    setState(() {
      gameStatus = checkResult();
    });
  }

  Future<void> dealerDrawWithDelay() async {
    while (handValue(dealerHand) < 17) {
      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        dealerHand.add(deck.removeLast());
      });
    }
  }

  String checkResult() {
    int p = handValue(playerHand);
    int d = handValue(dealerHand);

    if (d > 21) return '莊家爆牌！玩家勝';
    if (p > d) return '玩家勝';
    if (p < d) return '莊家勝';
    return '平手'; // 包含 21 vs 21
  }

  /* ================= UI ================= */

  Widget buildHand(String title, List<PlayingCard> hand, bool dealer) {
    bool hide = dealer && hideDealerCard;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title（點數：${hide ? '?' : handValue(hand)}）',
          style: const TextStyle(fontSize: 20),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: List.generate(hand.length, (i) {
            if (hide && i == 0) return cardWidget('🂠');
            return cardWidget(hand[i].toString());
          }),
        )
      ],
    );
  }

  Widget cardWidget(String t) {
    return Container(
      width: 60,
      height: 80,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        t,
        style: const TextStyle(fontSize: 24, color: Colors.black),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('21 點 Blackjack')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            buildHand('莊家', dealerHand, true),
            const SizedBox(height: 24),
            buildHand('玩家', playerHand, false),
            const SizedBox(height: 24),
            Text(gameStatus, style: const TextStyle(fontSize: 22)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(onPressed: startGame, child: const Text('開始')),
                ElevatedButton(
                  onPressed: gameStatus == '你的回合' ? playerHit : null,
                  child: const Text('要牌'),
                ),
                ElevatedButton(
                  onPressed: gameStatus == '你的回合' ? playerStand : null,
                  child: const Text('停牌'),
                ),
                ElevatedButton(onPressed: resetGame, child: const Text('重來')),
              ],
            )
          ],
        ),
      ),
    );
  }
}
