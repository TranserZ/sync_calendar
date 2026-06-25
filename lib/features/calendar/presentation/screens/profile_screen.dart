import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/user_prefs_provider.dart';
import '../../../../core/theme/app_theme.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final prefs = ref.watch(userPrefsProvider);

    final startStr = '${prefs.dayStartHour.toString().padLeft(2, '0')}:00';
    final endStr = '${prefs.dayEndHour.toString().padLeft(2, '0')}:00';
    final slotStr = prefs.slotMinutes == 60 ? '1시간' : '${prefs.slotMinutes}분';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '내 정보',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          const SizedBox(height: 32),

          // ── 프로필 헤더 ───────────────────────────────────────
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppTheme.dustyPink.withValues(alpha: 0.2),
                  backgroundImage: user?.photoURL != null
                      ? NetworkImage(user!.photoURL!)
                      : null,
                  child: user?.photoURL == null
                      ? Text(
                          user?.displayName?.isNotEmpty == true
                              ? user!.displayName![0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 32,
                            color: AppTheme.chocolateDark,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  user?.displayName ?? '이름 없음',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.chocolateDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E8E0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.link_rounded,
                        size: 14,
                        color: AppTheme.chocolateLight,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Google 계정 연결됨',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 36),

          // ── 기본 설정 ─────────────────────────────────────────
          _SectionHeader('기본 설정'),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEDD9D0)),
            ),
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.schedule_rounded,
                  label: '기본 가용 시간',
                  value: '$startStr ~ $endStr',
                  onTap: () => _editHours(context, ref, prefs),
                ),
                const Divider(
                    height: 1,
                    indent: 20,
                    endIndent: 20,
                    color: Color(0xFFF0E8E0)),
                _SettingRow(
                  icon: Icons.timelapse_rounded,
                  label: '기본 슬롯 단위',
                  value: slotStr,
                  onTap: () => _editSlot(context, ref, prefs),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '방을 만들 때 자동으로 적용되는 기본값이에요.',
              style: TextStyle(fontSize: 12, color: Colors.grey[400]),
            ),
          ),

          const SizedBox(height: 36),

          // ── 로그아웃 ──────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _confirmSignOut(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red[400],
                side: BorderSide(color: Colors.red[300]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                '로그아웃',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _editHours(
      BuildContext context, WidgetRef ref, UserPrefs prefs) async {
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (_) => _HoursDialog(
        initialStart: prefs.dayStartHour,
        initialEnd: prefs.dayEndHour,
      ),
    );
    if (result != null && context.mounted) {
      final n = ref.read(userPrefsProvider.notifier);
      await n.setDayStartHour(result.$1);
      await n.setDayEndHour(result.$2);
    }
  }

  Future<void> _editSlot(
      BuildContext context, WidgetRef ref, UserPrefs prefs) async {
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppTheme.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('슬롯 단위'),
        children: [15, 30, 60].map((m) {
          final label = m == 60 ? '1시간' : '$m분';
          final selected = m == prefs.slotMinutes;
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, m),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected
                          ? AppTheme.chocolateDark
                          : Colors.grey[700],
                    ),
                  ),
                  if (selected) ...[
                    const Spacer(),
                    const Icon(Icons.check_rounded,
                        size: 18, color: AppTheme.chocolateDark),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
    if (result != null && context.mounted) {
      await ref.read(userPrefsProvider.notifier).setSlotMinutes(result);
    }
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cream,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:
            const Text('로그아웃', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('정말 로그아웃하시겠어요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              foregroundColor: Colors.white,
            ),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(authServiceProvider).signOut();
    }
  }
}

// ── 시간 범위 다이얼로그 ──────────────────────────────────────────────────────

class _HoursDialog extends StatefulWidget {
  final int initialStart;
  final int initialEnd;
  const _HoursDialog({required this.initialStart, required this.initialEnd});

  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  late int _start;
  late int _end;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart;
    _end = widget.initialEnd;
  }

  Future<void> _pickHour({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final hours = isStart
        ? List.generate(24, (i) => i)
        : List.generate(24, (i) => i + 1);
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppTheme.cream,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isStart ? '시작 시간' : '종료 시간'),
        children: hours
            .map((h) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, h),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Text(
                          '${h.toString().padLeft(2, '0')}:00',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: h == current
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: h == current
                                ? AppTheme.chocolateDark
                                : Colors.grey[700],
                          ),
                        ),
                        if (h == current) ...[
                          const Spacer(),
                          const Icon(Icons.check_rounded,
                              size: 16, color: AppTheme.chocolateDark),
                        ],
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        if (isStart) {
          _start = result;
        } else {
          _end = result;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        '기본 가용 시간',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: Row(
        children: [
          Expanded(
            child: _TimeTile(
              label: '시작',
              timeStr: '${_start.toString().padLeft(2, '0')}:00',
              onTap: () => _pickHour(isStart: true),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              '~',
              style: TextStyle(color: Colors.grey[400], fontSize: 20),
            ),
          ),
          Expanded(
            child: _TimeTile(
              label: '종료',
              timeStr: '${_end.toString().padLeft(2, '0')}:00',
              onTap: () => _pickHour(isStart: false),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_end <= _start) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('종료 시간이 시작 시간보다 커야 해요')),
              );
              return;
            }
            Navigator.pop(context, (_start, _end));
          },
          child: const Text('저장'),
        ),
      ],
    );
  }
}

class _TimeTile extends StatelessWidget {
  final String label;
  final String timeStr;
  final VoidCallback onTap;

  const _TimeTile({
    required this.label,
    required this.timeStr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEDD9D0)),
              ),
              child: Row(
                children: [
                  Text(
                    timeStr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppTheme.chocolateDark,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.expand_more_rounded,
                      color: Colors.grey[400], size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 보조 위젯 ────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppTheme.dustyPinkDark),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.chocolateDark,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}
