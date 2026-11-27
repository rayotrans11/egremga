import 'package:flutter/material.dart';

abstract class AdService {
  Future<bool> showRewardedAd(BuildContext context, {required String rewardDescription});
}

class FakeAdService implements AdService {
  @override
  Future<bool> showRewardedAd(BuildContext context, {required String rewardDescription}) async {
    bool rewarded = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return _RewardedAdMockDialog(rewardDescription: rewardDescription);
      },
    ).then((result) {
      if (result == true) rewarded = true;
    });

    return rewarded;
  }
}

class _RewardedAdMockDialog extends StatefulWidget {
  final String rewardDescription;
  const _RewardedAdMockDialog({required this.rewardDescription});

  @override
  State<_RewardedAdMockDialog> createState() => _RewardedAdMockDialogState();
}

class _RewardedAdMockDialogState extends State<_RewardedAdMockDialog> {
  int _secondsLeft = 3;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() async {
    while (_secondsLeft > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          _secondsLeft--;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black.withOpacity(0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('ADVERTISEMENT', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                Text(
                  _secondsLeft > 0 ? 'Reward in ${_secondsLeft}s' : 'Reward ready!',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade900,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.rocket_launch_rounded, size: 50, color: Colors.cyanAccent),
                  const SizedBox(height: 12),
                  Text(
                    widget.rewardDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _secondsLeft == 0
                  ? () => Navigator.of(context).pop(true)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.greenAccent.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              child: Text(
                _secondsLeft == 0 ? 'CLAIM REWARD' : 'Please wait...',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
