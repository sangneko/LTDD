import 'package:flutter/material.dart';

enum ArFilterStyle {
  glasses('Kính Cyber', Icons.face_retouching_natural),
  crown('Vương miện', Icons.workspace_premium),
  cat('Mèo Neon', Icons.pets),
  scifiHud('Khung AI', Icons.center_focus_strong),
  none('Tắt Filter', Icons.visibility_off);

  final String label;
  final IconData icon;
  const ArFilterStyle(this.label, this.icon);
}

enum GameDifficulty {
  easy('Dễ', roundSeconds: 7, requiredHoldMs: 320, maxLives: 5),
  normal('Vừa', roundSeconds: 5, requiredHoldMs: 420, maxLives: 3),
  hard('Khó', roundSeconds: 3, requiredHoldMs: 520, maxLives: 2);

  final String label;
  final int roundSeconds;
  final int requiredHoldMs;
  final int maxLives;

  const GameDifficulty(
    this.label, {
    required this.roundSeconds,
    required this.requiredHoldMs,
    required this.maxLives,
  });
}

enum GameMode {
  classic('Cổ điển (Theo mạng)', Icons.favorite),
  timeAttack('Đua 60 giây', Icons.timer);

  final String label;
  final IconData icon;
  const GameMode(this.label, this.icon);
}

class GameSettings {
  final ArFilterStyle filterStyle;
  final GameDifficulty difficulty;
  final GameMode gameMode;
  final bool mirrorCamera;
  final bool showFps;
  final bool enableHaptics;
  final bool highSensitivity;
  final bool hdCamera; // false = Ưu tiên 60 FPS siêu mượt, true = Camera HD sắc nét

  const GameSettings({
    this.filterStyle = ArFilterStyle.glasses,
    this.difficulty = GameDifficulty.normal,
    this.gameMode = GameMode.classic,
    this.mirrorCamera = true,
    this.showFps = true,
    this.enableHaptics = true,
    this.highSensitivity = false,
    this.hdCamera = false,
  });

  GameSettings copyWith({
    ArFilterStyle? filterStyle,
    GameDifficulty? difficulty,
    GameMode? gameMode,
    bool? mirrorCamera,
    bool? showFps,
    bool? enableHaptics,
    bool? highSensitivity,
    bool? hdCamera,
  }) {
    return GameSettings(
      filterStyle: filterStyle ?? this.filterStyle,
      difficulty: difficulty ?? this.difficulty,
      gameMode: gameMode ?? this.gameMode,
      mirrorCamera: mirrorCamera ?? this.mirrorCamera,
      showFps: showFps ?? this.showFps,
      enableHaptics: enableHaptics ?? this.enableHaptics,
      highSensitivity: highSensitivity ?? this.highSensitivity,
      hdCamera: hdCamera ?? this.hdCamera,
    );
  }
}

class GameSettingsSheet extends StatefulWidget {
  final GameSettings initialSettings;
  final ValueChanged<GameSettings> onChanged;

  const GameSettingsSheet({
    super.key,
    required this.initialSettings,
    required this.onChanged,
  });

  @override
  State<GameSettingsSheet> createState() => _GameSettingsSheetState();
}

class _GameSettingsSheetState extends State<GameSettingsSheet> {
  late GameSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  void _update(GameSettings next) {
    setState(() => _settings = next);
    widget.onChanged(next);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14141C).withValues(alpha: 0.94),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: const Border(top: BorderSide(color: Colors.white24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.tune, color: Colors.amberAccent, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Cài đặt trò chơi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),

              // 1. Chọn Filter AR
              _buildSectionTitle('FILTER NHẬN DIỆN KHUÔN MẶT (AR 60FPS)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ArFilterStyle.values.map((style) {
                  final bool selected = _settings.filterStyle == style;
                  return ChoiceChip(
                    avatar: Icon(
                      style.icon,
                      size: 18,
                      color: selected ? Colors.black : Colors.white70,
                    ),
                    label: Text(style.label),
                    selected: selected,
                    selectedColor: Colors.amberAccent,
                    backgroundColor: Colors.white10,
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) =>
                        _update(_settings.copyWith(filterStyle: style)),
                  );
                }).toList(),
              ),

              // 2. Chế độ chơi
              _buildSectionTitle('CHẾ ĐỘ CHƠI (ÁP DỤNG VÁN MỚI)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GameMode.values.map((mode) {
                  final bool selected = _settings.gameMode == mode;
                  return ChoiceChip(
                    avatar: Icon(
                      mode.icon,
                      size: 18,
                      color: selected ? Colors.black : Colors.white70,
                    ),
                    label: Text(mode.label),
                    selected: selected,
                    selectedColor: Colors.cyanAccent,
                    backgroundColor: Colors.white10,
                    labelStyle: TextStyle(
                      color: selected ? Colors.black : Colors.white,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) =>
                        _update(_settings.copyWith(gameMode: mode)),
                  );
                }).toList(),
              ),

              // 3. Độ khó
              _buildSectionTitle('ĐỘ KHÓ'),
              Row(
                children: GameDifficulty.values.map((diff) {
                  final bool selected = _settings.difficulty == diff;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(
                            '${diff.label} (${diff.roundSeconds}s)',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        selected: selected,
                        selectedColor: Colors.greenAccent,
                        backgroundColor: Colors.white10,
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : Colors.white,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) =>
                            _update(_settings.copyWith(difficulty: diff)),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 12),
              const Divider(color: Colors.white12),

              // 4. Các nút gạt hệ thống & camera
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: Colors.amberAccent,
                secondary: const Icon(Icons.flip, color: Colors.white70),
                title: const Text(
                  'Hiệu ứng soi gương Camera',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                subtitle: const Text(
                  'Quay sang trái thì hình sang trái',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _settings.mirrorCamera,
                onChanged: (val) =>
                    _update(_settings.copyWith(mirrorCamera: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: Colors.amberAccent,
                secondary: const Icon(Icons.hd_outlined, color: Colors.white70),
                title: const Text(
                  'Camera độ phân giải HD',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                subtitle: const Text(
                  'Tắt để ưu tiên tốc độ bắt AI & giữ 60 FPS ổn định nhất',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _settings.hdCamera,
                onChanged: (val) => _update(_settings.copyWith(hdCamera: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: Colors.amberAccent,
                secondary: const Icon(Icons.bolt, color: Colors.white70),
                title: const Text(
                  'Tăng độ nhạy nhận diện',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                subtitle: const Text(
                  'Dễ bắt biểu cảm hơn khi ánh sáng yếu',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _settings.highSensitivity,
                onChanged: (val) =>
                    _update(_settings.copyWith(highSensitivity: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: Colors.amberAccent,
                secondary: const Icon(Icons.speed, color: Colors.white70),
                title: const Text(
                  'Hiển thị bộ đếm FPS',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                value: _settings.showFps,
                onChanged: (val) => _update(_settings.copyWith(showFps: val)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: Colors.amberAccent,
                secondary: const Icon(Icons.vibration, color: Colors.white70),
                title: const Text(
                  'Rung phản hồi (Haptic)',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
                value: _settings.enableHaptics,
                onChanged: (val) =>
                    _update(_settings.copyWith(enableHaptics: val)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
