import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:async';
import 'dart:math' as math;

void main() {
  runApp(const FeedTheLionApp());
}

class FeedTheLionApp extends StatelessWidget {
  const FeedTheLionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Feed the Lion',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const LionGameScreen(),
    );
  }
}

class LionGameScreen extends StatefulWidget {
  const LionGameScreen({super.key});

  @override
  State<LionGameScreen> createState() => _LionGameScreenState();
}

class _LionGameScreenState extends State<LionGameScreen> with TickerProviderStateMixin {
  int _score = 0;
  bool _isHappy = false;
  bool _showStars = false;
  bool _showGreatJob = false;
  bool _showReward = false;
  String _targetFood = 'apple';
  double _lionScale = 1.0;
  double _lionYOffset = 0.0;
  String? _shakingFood;

  final AudioPlayer _audioPlayer = AudioPlayer();

  final Map<String, String> _foodIcons = {
    'apple': '🍎',
    'banana': '🍌',
    'grapes': '🍇',
  };

  void _playSound(String fileName) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/$fileName'));
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  void _feedLion(String foodType) {
    if (_isHappy || _showReward) return;

    if (foodType == _targetFood) {
      _playSound('success.mp3');
      setState(() {
        _score++;
        _isHappy = true;
        _showStars = true;
        _showGreatJob = true;
        _lionScale = 1.3;
        _lionYOffset = -30.0; // Jump up
      });

      // Reward at 5 points
      if (_score > 0 && _score % 5 == 0) {
        Timer(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _showReward = true);
        });
      }

      Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isHappy = false;
            _showStars = false;
            _showGreatJob = false;
            _lionScale = 1.0;
            _lionYOffset = 0.0;
            final foods = _foodIcons.keys.toList();
            _targetFood = (foods..shuffle()).first;
          });
        }
      });
    } else {
      _playSound('oops.mp3');
      setState(() {
        _shakingFood = foodType;
        _lionScale = 0.9;
      });
      
      // Reset shake and scale
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          setState(() {
            _shakingFood = null;
            _lionScale = 1.0;
          });
        }
      });
      
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Try Again 😊'),
          backgroundColor: Colors.orangeAccent,
          duration: Duration(milliseconds: 800),
        ),
      );
    }
  }

  void _resetGame() {
    setState(() {
      _score = 0;
      _showReward = false;
      _isHappy = false;
      _showStars = false;
      _targetFood = 'apple';
      _lionScale = 1.0;
      _lionYOffset = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const _GameBackground(),

          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    _buildScoreBoard(),
                    const SizedBox(height: 10),
                    _buildLionArea(),
                    const SizedBox(height: 10),
                    
                    // 🎉 Great Job! Animation
                    AnimatedOpacity(
                      opacity: _showGreatJob ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      child: const Text(
                        '🎉 Great Job!',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                          shadows: [Shadow(blurRadius: 10, color: Colors.white)],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    _buildFoodButtons(),
                  ],
                ),
              ),
            ),
          ),

          if (_showReward) _buildRewardOverlay(),
        ],
      ),
    );
  }

  Widget _buildScoreBoard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.orange, size: 40),
          const SizedBox(width: 10),
          Text(
            'Score: $_score',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.brown,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLionArea() {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (_showStars) const _StarsOverlay(),
        
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.elasticOut,
          transform: Matrix4.translationValues(0, _lionYOffset, 0)..scale(_lionScale, _lionScale, 1.0),
          child: Column(
            children: [
              if (!_isHappy)
                _Bubble(text: 'Feed me: ${_foodIcons[_targetFood]}'),
              const SizedBox(height: 10),
              SizedBox(
                height: 220,
                width: 220,
                child: Image.asset(
                  _isHappy ? 'assets/lion_happy.png' : 'assets/lion_hungry.png',
                  errorBuilder: (context, error, stackTrace) =>
                      Center(
                        child: Text(
                          _isHappy ? '🦁💖' : '🦁',
                          style: const TextStyle(fontSize: 160),
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFoodButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _foodIcons.entries.map((entry) {
        return _ShakeableWidget(
          isShaking: _shakingFood == entry.key,
          child: _FoodButton(
            type: entry.key,
            emoji: entry.value,
            onTap: () => _feedLion(entry.key),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRewardOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 100)),
            const SizedBox(height: 10),
            const Text(
              'Congratulations!',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 5),
            const Text(
              'You fed the lion!',
              style: TextStyle(fontSize: 22, color: Colors.white70),
            ),
            const SizedBox(height: 15),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star, color: Colors.yellow, size: 40),
                Icon(Icons.star, color: Colors.yellow, size: 40),
                Icon(Icons.star, color: Colors.yellow, size: 40),
                Icon(Icons.star, color: Colors.yellow, size: 40),
                Icon(Icons.star, color: Colors.yellow, size: 40),
              ],
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _resetGame,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text('Play Again', style: TextStyle(fontSize: 24, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShakeableWidget extends StatefulWidget {
  final Widget child;
  final bool isShaking;
  const _ShakeableWidget({required this.child, required this.isShaking});
  @override
  State<_ShakeableWidget> createState() => _ShakeableWidgetState();
}

class _ShakeableWidgetState extends State<_ShakeableWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 400), vsync: this);
  }
  @override
  void didUpdateWidget(_ShakeableWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isShaking) _controller.forward(from: 0);
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final Animation<double> offsetAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: 0.0), weight: 1),
    ]).animate(_controller);
    return AnimatedBuilder(
      animation: offsetAnimation,
      builder: (context, child) => Transform.translate(
        offset: Offset(offsetAnimation.value, 0),
        child: widget.child,
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  const _Bubble({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)],
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _GameBackground extends StatelessWidget {
  const _GameBackground();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.lightBlue[100]!, Colors.green[50]!],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(top: 60, left: 30, child: Text('☁️', style: TextStyle(fontSize: 45))),
          const Positioned(top: 100, right: 60, child: Text('☁️', style: TextStyle(fontSize: 55))),
          const Positioned(top: 40, right: 150, child: Text('☁️', style: TextStyle(fontSize: 35))),
          Positioned(bottom: 120, left: 10, child: const Text('🌳', style: TextStyle(fontSize: 60))),
          Positioned(bottom: 110, right: 15, child: const Text('🌳', style: TextStyle(fontSize: 65))),
          Positioned(bottom: 30, left: 60, child: const Text('🌼', style: TextStyle(fontSize: 30))),
          Positioned(bottom: 25, right: 80, child: const Text('🌸', style: TextStyle(fontSize: 30))),
          Positioned(bottom: 40, left: 160, child: const Text('🌻', style: TextStyle(fontSize: 40))),
          Positioned(bottom: 20, right: 180, child: const Text('🌷', style: TextStyle(fontSize: 30))),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 120,
              color: Colors.green.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodButton extends StatelessWidget {
  final String type;
  final String emoji;
  final VoidCallback onTap;
  const _FoodButton({required this.type, required this.emoji, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ],
            ),
            child: SizedBox(
              height: 55,
              width: 55,
              child: Image.asset(
                'assets/$type.png',
                errorBuilder: (context, error, stackTrace) =>
                    Center(child: Text(emoji, style: const TextStyle(fontSize: 40))),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            type.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.brown),
          )
        ],
      ),
    );
  }
}

class _StarsOverlay extends StatelessWidget {
  const _StarsOverlay();
  @override
  Widget build(BuildContext context) {
    final random = math.Random();
    return Stack(
      children: List.generate(15, (index) {
        return Positioned(
          left: 100 + (random.nextDouble() - 0.5) * 400,
          top: 100 + (random.nextDouble() - 0.5) * 400,
          child: const _FloatingStar(),
        );
      }),
    );
  }
}

class _FloatingStar extends StatefulWidget {
  const _FloatingStar();
  @override
  State<_FloatingStar> createState() => _FloatingStarState();
}

class _FloatingStarState extends State<_FloatingStar> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final Color _color = [Colors.yellow, Colors.pinkAccent, Colors.cyanAccent, Colors.orangeAccent][math.Random().nextInt(4)];
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..forward();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: ScaleTransition(
        scale: _controller,
        child: Icon(Icons.star, color: _color, size: 45),
      ),
    );
  }
}
