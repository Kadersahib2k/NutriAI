import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../../controllers/reminder_global_settings_controller.dart';
import '../../models/reminder_global_settings.dart';
import '../../services/reminder_error_handler.dart';

class ReminderSettingsPage extends StatefulWidget {
  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState() => _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> {
  late ReminderGlobalSettings _formState;

  final List<String> _soundOptions = ['default', 'gentle_chime', 'energetic', 'silent'];
  final List<String> _vibrationPatterns = ['standard', 'strong', 'pulse'];
  final List<String> _timeZoneModes = ['device_default', 'auto_detect', 'manual'];
  final List<String> _weekDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  void initState() {
    super.initState();
    _formState = reminderGlobalSettingsController.settings;
    reminderGlobalSettingsController.init().then((_) {
      if (mounted) {
        setState(() {
          _formState = reminderGlobalSettingsController.settings;
        });
      }
    });
  }

  Future<void> _selectTime(String currentTime, Function(String) onPicked) async {
    final parts = currentTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 0,
    );

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      onPicked(formatted);
    }
  }

  Future<void> _handleSave() async {
    final firestoreSynced = await reminderGlobalSettingsController.saveSettings(_formState);
    if (mounted) {
      if (firestoreSynced) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved & synced to Firestore! ☁️'),
            backgroundColor: Color(0xFF10B981),
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ReminderErrorHandler.showErrorModal(
          context,
          ReminderErrorType.syncFailure,
          customDetail: 'Settings saved locally on device. Will auto-sync to Firestore once reconnected.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const emeraldAccent = Color(0xFF10B981);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Reminder Settings',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded, color: emeraldAccent, size: 26),
            onPressed: _handleSave,
            tooltip: 'Save Settings',
          ),
        ],
      ),
      body: reminderGlobalSettingsController.isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Sound & Haptics Section
                  _buildSectionTitle('Sound & Haptics', Icons.volume_up_rounded, textColor),
                  _buildCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    child: Column(
                      children: [
                        _buildDropdownRow(
                          title: 'Notification Sound',
                          value: _formState.sound,
                          options: _soundOptions,
                          labelMapper: (val) => val.replaceAll('_', ' ').toUpperCase(),
                          onChanged: (val) {
                            if (val != null) setState(() => _formState = _formState.copyWith(sound: val));
                          },
                          textColor: textColor,
                          subtextColor: subtextColor,
                        ),
                        const Divider(),
                        _buildSwitchRow(
                          title: 'Vibration',
                          subtitle: 'Vibrate device on notification delivery',
                          value: _formState.vibrationEnabled,
                          onChanged: (val) => setState(() => _formState = _formState.copyWith(vibrationEnabled: val)),
                          textColor: textColor,
                          subtextColor: subtextColor,
                          accentColor: emeraldAccent,
                        ),
                        if (_formState.vibrationEnabled) ...[
                          const Divider(),
                          _buildDropdownRow(
                            title: 'Vibration Pattern',
                            value: _formState.vibrationPattern,
                            options: _vibrationPatterns,
                            labelMapper: (val) => val.toUpperCase(),
                            onChanged: (val) {
                              if (val != null) setState(() => _formState = _formState.copyWith(vibrationPattern: val));
                            },
                            textColor: textColor,
                            subtextColor: subtextColor,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 2. Quiet Hours Section
                  _buildSectionTitle('Quiet Hours', Icons.nights_stay_rounded, textColor),
                  _buildCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    child: Column(
                      children: [
                        _buildSwitchRow(
                          title: 'Enable Quiet Hours',
                          subtitle: 'Pause non-urgent reminders during sleep hours',
                          value: _formState.quietHoursEnabled,
                          onChanged: (val) => setState(() => _formState = _formState.copyWith(quietHoursEnabled: val)),
                          textColor: textColor,
                          subtextColor: subtextColor,
                          accentColor: emeraldAccent,
                        ),
                        if (_formState.quietHoursEnabled) ...[
                          const Divider(),
                          _buildTimePickerRow(
                            title: 'Start Time',
                            timeStr: _formState.quietHoursStart,
                            onTap: () => _selectTime(_formState.quietHoursStart, (picked) {
                              setState(() => _formState = _formState.copyWith(quietHoursStart: picked));
                            }),
                            textColor: textColor,
                            accentColor: emeraldAccent,
                          ),
                          const Divider(),
                          _buildTimePickerRow(
                            title: 'End Time',
                            timeStr: _formState.quietHoursEnd,
                            onTap: () => _selectTime(_formState.quietHoursEnd, (picked) {
                              setState(() => _formState = _formState.copyWith(quietHoursEnd: picked));
                            }),
                            textColor: textColor,
                            accentColor: emeraldAccent,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3. Time & Time Zone Section
                  _buildSectionTitle('Time & Time Zone', Icons.schedule_rounded, textColor),
                  _buildCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    child: Column(
                      children: [
                        _buildTimeFormatSelector(textColor, emeraldAccent),
                        const Divider(),
                        _buildDropdownRow(
                          title: 'Time Zone Mode',
                          value: _formState.timeZoneMode,
                          options: _timeZoneModes,
                          labelMapper: (val) => val.replaceAll('_', ' ').toUpperCase(),
                          onChanged: (val) {
                            if (val != null) setState(() => _formState = _formState.copyWith(timeZoneMode: val));
                          },
                          textColor: textColor,
                          subtextColor: subtextColor,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4. Summaries & Reports Section
                  _buildSectionTitle('Summaries & Reports', Icons.assessment_rounded, textColor),
                  _buildCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    child: Column(
                      children: [
                        _buildSwitchRow(
                          title: 'Daily Summary Notification',
                          subtitle: 'Receive a daily recap of meals, water & habits',
                          value: _formState.dailySummaryEnabled,
                          onChanged: (val) => setState(() => _formState = _formState.copyWith(dailySummaryEnabled: val)),
                          textColor: textColor,
                          subtextColor: subtextColor,
                          accentColor: emeraldAccent,
                        ),
                        if (_formState.dailySummaryEnabled) ...[
                          const Divider(),
                          _buildTimePickerRow(
                            title: 'Summary Delivery Time',
                            timeStr: _formState.dailySummaryTime,
                            onTap: () => _selectTime(_formState.dailySummaryTime, (picked) {
                              setState(() => _formState = _formState.copyWith(dailySummaryTime: picked));
                            }),
                            textColor: textColor,
                            accentColor: emeraldAccent,
                          ),
                        ],
                        const Divider(),
                        _buildSwitchRow(
                          title: 'Weekly Report Notification',
                          subtitle: 'Receive a weekly progress & streak report',
                          value: _formState.weeklyReportEnabled,
                          onChanged: (val) => setState(() => _formState = _formState.copyWith(weeklyReportEnabled: val)),
                          textColor: textColor,
                          subtextColor: subtextColor,
                          accentColor: emeraldAccent,
                        ),
                        if (_formState.weeklyReportEnabled) ...[
                          const Divider(),
                          _buildDropdownRow(
                            title: 'Report Delivery Day',
                            value: _formState.weeklyReportDay,
                            options: _weekDays,
                            labelMapper: (val) => val,
                            onChanged: (val) {
                              if (val != null) setState(() => _formState = _formState.copyWith(weeklyReportDay: val));
                            },
                            textColor: textColor,
                            subtextColor: subtextColor,
                          ),
                          const Divider(),
                          _buildTimePickerRow(
                            title: 'Report Delivery Time',
                            timeStr: _formState.weeklyReportTime,
                            onTap: () => _selectTime(_formState.weeklyReportTime, (picked) {
                              setState(() => _formState = _formState.copyWith(weeklyReportTime: picked));
                            }),
                            textColor: textColor,
                            accentColor: emeraldAccent,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: reminderGlobalSettingsController.isSyncingCloud ? null : _handleSave,
                      icon: reminderGlobalSettingsController.isSyncingCloud
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.cloud_upload_rounded),
                      label: Text(
                        reminderGlobalSettingsController.isSyncingCloud ? 'Syncing...' : 'Save & Sync to Firestore',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: emeraldAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF10B981)),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required bool isDark,
    required Color cardColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color textColor,
    required Color subtextColor,
    required Color accentColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: subtextColor, fontSize: 11)),
            ],
          ),
        ),
        Switch(
          value: value,
          activeColor: accentColor,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDropdownRow({
    required String title,
    required String value,
    required List<String> options,
    required String Function(String) labelMapper,
    required ValueChanged<String?> onChanged,
    required Color textColor,
    required Color subtextColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
        DropdownButton<String>(
          value: options.contains(value) ? value : options.first,
          underline: const SizedBox(),
          onChanged: onChanged,
          items: options.map((opt) {
            return DropdownMenuItem<String>(
              value: opt,
              child: Text(labelMapper(opt), style: TextStyle(color: textColor, fontSize: 13)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTimePickerRow({
    required String title,
    required String timeStr,
    required VoidCallback onTap,
    required Color textColor,
    required Color accentColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time_rounded, size: 16, color: accentColor),
                const SizedBox(width: 6),
                Text(
                  timeStr,
                  style: TextStyle(color: accentColor, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeFormatSelector(Color textColor, Color accentColor) {
    final is12h = _formState.timeFormat == '12h';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Time Format', style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _formState = _formState.copyWith(timeFormat: '12h')),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: is12h ? accentColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '12-Hour',
                    style: TextStyle(
                      color: is12h ? Colors.white : textColor,
                      fontSize: 12,
                      fontWeight: is12h ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _formState = _formState.copyWith(timeFormat: '24h')),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: !is12h ? accentColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '24-Hour',
                    style: TextStyle(
                      color: !is12h ? Colors.white : textColor,
                      fontSize: 12,
                      fontWeight: !is12h ? FontWeight.bold : FontWeight.normal,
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
}
