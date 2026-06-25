import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/room_provider.dart';
import '../../../../core/theme/app_theme.dart';
import 'room_detail_screen.dart';

class RoomJoinScreen extends ConsumerStatefulWidget {
  final String? initialCode;
  const RoomJoinScreen({super.key, this.initialCode});

  @override
  ConsumerState<RoomJoinScreen> createState() => _RoomJoinScreenState();
}

class _RoomJoinScreenState extends ConsumerState<RoomJoinScreen> {
  late final TextEditingController _codeCtrl;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.initialCode ?? '');
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _joining = true);
    try {
      await ref.read(roomNotifierProvider.notifier).joinRoom(code);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => RoomDetailScreen(roomId: code)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('참여 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('초대 코드로 참여')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppTheme.dustyPink.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.vpn_key_rounded,
                    size: 42,
                    color: AppTheme.dustyPinkDark,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                '초대 코드를 입력하세요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.chocolateDark,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '방장이 공유한 코드를 붙여넣으세요',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 44),
              TextField(
                controller: _codeCtrl,
                autofocus: widget.initialCode == null,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _join(),
                style: const TextStyle(
                  color: AppTheme.chocolateDark,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.2,
                ),
                decoration: InputDecoration(
                  labelText: '초대 코드',
                  labelStyle: TextStyle(
                    color: Colors.grey[500],
                    letterSpacing: 0,
                  ),
                  hintText: '예) abc123...',
                  hintStyle: TextStyle(
                    color: Colors.grey[400],
                    letterSpacing: 0,
                    fontWeight: FontWeight.w400,
                  ),
                  prefixIcon: const Icon(
                    Icons.tag_rounded,
                    color: AppTheme.dustyPinkDark,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFEDD9D0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: AppTheme.dustyPinkDark, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _joining ? null : _join,
                  child: _joining
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('참여하기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
