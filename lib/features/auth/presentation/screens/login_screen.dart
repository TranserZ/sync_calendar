import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../../../../core/theme/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _loading = false;

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('로그인 실패: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enterWithInviteCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _InviteCodeDialog(),
    );
    if (code == null || code.isEmpty) return;
    ref.read(pendingRoomCodeProvider.notifier).set(code);
    await _signIn();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.chocolateDark,
      // 다이얼로그 키보드로 인해 로그인 화면 body가 리사이즈되어 overflow 발생 방지
      resizeToAvoidBottomInset: false,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.chocolateLight, AppTheme.chocolateDark],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 52),
                const _PrivateCalendarCard(),
                const SizedBox(height: 20),
                const Icon(
                  Icons.arrow_downward_rounded,
                  color: Color(0x99FFFFFF),
                  size: 22,
                ),
                const SizedBox(height: 16),
                const _DayChipRow(),
                const SizedBox(height: 36),
                const Text(
                  '일정은 숨기고,\n빈 시간만 공유',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Text(
                  '내 약속 내용은 아무도 볼 수 없어요.\n겹치는 \'가능한 시간\'만 모두에게 보입니다.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.72),
                    height: 1.65,
                  ),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                if (_loading)
                  const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  )
                else ...[
                  _GoogleButton(onTap: _signIn),
                  const SizedBox(height: 10),
                  _InviteCodeButton(onTap: _enterWithInviteCode),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Private Calendar Card ────────────────────────────────────────────────────

class _PrivateCalendarCard extends StatelessWidget {
  const _PrivateCalendarCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '내 캘린더',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.chocolateDark,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 11, color: AppTheme.chocolateLight),
                    SizedBox(width: 4),
                    Text(
                      '비공개',
                      style: TextStyle(fontSize: 11, color: AppTheme.chocolateLight, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _BlurredLine(width: double.infinity, opacity: 0.12),
          const SizedBox(height: 9),
          _BlurredLine(width: 200, opacity: 0.08),
          const SizedBox(height: 9),
          _BlurredLine(width: 240, opacity: 0.10),
        ],
      ),
    );
  }
}

class _BlurredLine extends StatelessWidget {
  final double width;
  final double opacity;

  const _BlurredLine({required this.width, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 11,
      decoration: BoxDecoration(
        color: AppTheme.chocolateDark.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}

// ─── Day Chips ────────────────────────────────────────────────────────────────

class _DayChipRow extends StatelessWidget {
  const _DayChipRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: ['화 가능', '수 가능', '금 가능']
          .map((label) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppTheme.dustyPink.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

// ─── Buttons ─────────────────────────────────────────────────────────────────

class _GoogleButton extends StatelessWidget {
  final VoidCallback onTap;

  const _GoogleButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppTheme.chocolateDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _GoogleG(),
            const SizedBox(width: 10),
            const Text(
              'Google로 시작하기',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.chocolateDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleG extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/google_logo.png',
      width: 20,
      height: 20,
      errorBuilder: (_, _, _) => const Text(
        'G',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4285F4),
        ),
      ),
    );
  }
}

class _InviteCodeButton extends StatelessWidget {
  final VoidCallback onTap;

  const _InviteCodeButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.chocolateLight.withValues(alpha: 0.55),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: const Text(
          '초대 코드로 입장',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

// ─── Invite Code Dialog ───────────────────────────────────────────────────────

class _InviteCodeDialog extends StatefulWidget {
  const _InviteCodeDialog();

  @override
  State<_InviteCodeDialog> createState() => _InviteCodeDialogState();
}

class _InviteCodeDialogState extends State<_InviteCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.cream,
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        '초대 코드 입력',
        style: TextStyle(
          color: AppTheme.chocolateDark,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(hintText: '초대 코드를 입력하세요'),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('취소', style: TextStyle(color: Colors.grey[500])),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('입장'),
        ),
      ],
    );
  }
}
