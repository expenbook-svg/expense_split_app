import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/expense.dart';
import '../services/receipt_scanner_service.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

/// Opens the Stitch-styled Add Expense & Receipt Scan modal bottom sheet.
Future<void> showAddExpenseSheet(
  BuildContext context,
  AppState appState, {
  bool startWithSplit = false,
  int initialMode = 0, // 0: Manual, 1: Scan Receipt, 2: Voice
  double? initialAmount,
  String? initialTitle,
  ExpenseCategory? initialCategory,
  String? initialReceiptPath,
  List<String>? initialSplitFriendIds,
  String? initialGroupId,
  String? initialGroupName,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => AddExpenseSheet(
        appState: appState,
        startWithSplit: startWithSplit,
        initialMode: initialMode,
        initialAmount: initialAmount,
        initialTitle: initialTitle,
        initialCategory: initialCategory,
        initialReceiptPath: initialReceiptPath,
        initialSplitFriendIds: initialSplitFriendIds,
        initialGroupId: initialGroupId,
        initialGroupName: initialGroupName,
      ),
    ),
  );
}

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({
    super.key,
    required this.appState,
    this.startWithSplit = false,
    this.initialMode = 0,
    this.initialAmount,
    this.initialTitle,
    this.initialCategory,
    this.initialReceiptPath,
    this.initialSplitFriendIds,
    this.initialGroupId,
    this.initialGroupName,
  });

  final AppState appState;
  final bool startWithSplit;
  final int initialMode;
  final double? initialAmount;
  final String? initialTitle;
  final ExpenseCategory? initialCategory;
  final String? initialReceiptPath;
  final List<String>? initialSplitFriendIds;
  final String? initialGroupId;
  final String? initialGroupName;

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final ReceiptScannerService _scannerService = ReceiptScannerService();
  final SpeechToText _speech = SpeechToText();

  late int _entryMode = widget.initialMode; // 0: Manual, 1: Scan, 2: Voice
  String _amountText = '0';
  ExpenseCategory? _selectedCategory;
  bool _categoryError = false;
  late bool _splitEnabled = widget.startWithSplit;
  late final Set<String> _selectedFriendIds = {
    ...?widget.initialSplitFriendIds,
  };
  bool _isScanning = false;
  bool _isLocating = false;
  bool _isSearchingLocation = false;
  List<String> _locationSuggestions = const [];
  Timer? _locationDebounce;
  bool _isVoiceListening = false;
  String _spokenPreview = '';
  ScannedReceiptResult? _scannedReceipt;
  String? _scanError;
  bool _showOpenSettings = false;

  static const _nativeChannel =
      MethodChannel('com.example.expense_split_app/native_bridge');

  double get _parsedAmount => double.tryParse(_amountText) ?? 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _amountText = widget.initialAmount!.toStringAsFixed(2);
    }
    if (widget.initialTitle != null && widget.initialTitle!.isNotEmpty) {
      _titleController.text = widget.initialTitle!;
    }
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory!;
    }
    if (widget.initialReceiptPath != null &&
        widget.initialReceiptPath!.isNotEmpty) {
      _scannedReceipt = ScannedReceiptResult(
        imagePath: widget.initialReceiptPath!,
        rawText: '',
        amount: widget.initialAmount,
        merchantTitle: widget.initialTitle,
        suggestedCategory: widget.initialCategory,
      );
    }
  }

  @override
  void dispose() {
    _locationDebounce?.cancel();
    _speech.stop();
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _onKeyTap(String key) {
    setState(() {
      if (key == 'backspace') {
        _amountText = _amountText.length > 1
            ? _amountText.substring(0, _amountText.length - 1)
            : '0';
        return;
      }
      if (key == '.') {
        if (!_amountText.contains('.')) {
          _amountText = '$_amountText.';
        }
        return;
      }
      if (_amountText.contains('.')) {
        final decimals = _amountText.split('.').last;
        if (decimals.length >= 2) return;
      }
      if (_amountText.length >= 8) return;
      _amountText = _amountText == '0' ? key : '$_amountText$key';
    });
  }

  Future<void> _grabCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        var status = await Permission.locationWhenInUse.status;
        if (!status.isGranted) {
          status = await Permission.locationWhenInUse.request();
        }
        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Location permission denied — enter place manually'),
              ),
            );
          }
          return;
        }
      }
      final label =
          await _nativeChannel.invokeMethod<String>('getCurrentLocation');
      if (!mounted) return;
      if (label == 'LOCATION_DISABLED') {
        await _nativeChannel.invokeMethod<void>('openLocationSettings');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Turn on Location, then tap the location icon again'),
          ),
        );
      } else if (label != null && label.trim().isNotEmpty) {
        setState(() {
          _locationController.text = label.trim();
          _locationSuggestions = const [];
        });
      } else {
        // Fallback: approximate city via IP if GPS fix times out indoors.
        try {
          final res = await http
              .get(Uri.parse('https://ipapi.co/json/'))
              .timeout(const Duration(seconds: 4));
          if (mounted && res.statusCode == 200) {
            final data = jsonDecode(res.body) as Map<String, dynamic>;
            final city = data['city']?.toString() ?? '';
            final region = data['region']?.toString() ?? '';
            final fallback = [city, region].where((s) => s.isNotEmpty).join(', ');
            if (fallback.isNotEmpty) {
              setState(() {
                _locationController.text = fallback;
                _locationSuggestions = const [];
              });
              return;
            }
          }
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Current location unavailable — enter place manually'),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not grab location — enter place manually'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _onLocationChanged(String query) {
    _locationDebounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      if (_locationSuggestions.isNotEmpty || _isSearchingLocation) {
        setState(() {
          _locationSuggestions = const [];
          _isSearchingLocation = false;
        });
      }
      return;
    }
    _locationDebounce = Timer(const Duration(milliseconds: 400), () {
      _searchLocationSuggestions(trimmed);
    });
  }

  Future<void> _searchLocationSuggestions(String query) async {
    if (!mounted) return;
    setState(() => _isSearchingLocation = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'json',
        'addressdetails': '1',
        'limit': '4',
      });
      final res = await http
          .get(uri, headers: {'User-Agent': 'ExpenseSplitApp/1.0'})
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        final suggestions = list
            .map((item) {
              final map = item as Map<String, dynamic>;
              final display = map['display_name']?.toString() ?? '';
              final parts = display.split(',').map((s) => s.trim()).toList();
              return parts.take(3).join(', ');
            })
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
        setState(() => _locationSuggestions = suggestions);
      }
    } catch (_) {
      // Ignore offline/timeout errors when typing location.
    } finally {
      if (mounted) setState(() => _isSearchingLocation = false);
    }
  }

  Future<void> _captureReceipt(ImageSource source) async {
    setState(() {
      _entryMode = 1;
      _isScanning = true;
      _scanError = null;
      _showOpenSettings = false;
    });

    try {
      final result = await _scannerService.captureAndScan(source: source);
      if (!mounted) return;
      if (result == null) {
        setState(() => _isScanning = false);
        return;
      }

      setState(() {
        _scannedReceipt = result;
        _isScanning = false;
        if (result.amount != null && result.amount! > 0) {
          _amountText = result.amount!.toStringAsFixed(2);
        }
        if (result.merchantTitle != null &&
            result.merchantTitle!.isNotEmpty) {
          _titleController.text = result.merchantTitle!;
        }
        if (result.suggestedCategory != null) {
          _selectedCategory = result.suggestedCategory!;
        }
      });
    } on CameraPermissionException catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanError = e.message;
        _showOpenSettings = e.isPermanentlyDenied;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanError = 'Camera error: $e';
      });
    }
  }

  Future<void> _toggleVoiceEntry() async {
    setState(() => _entryMode = 2);
    if (_isVoiceListening) {
      await _speech.stop();
      if (mounted) setState(() => _isVoiceListening = false);
      return;
    }

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isVoiceListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isVoiceListening = false);
        },
      );
      if (!available) {
        if (mounted) {
          setState(() {
            _spokenPreview = 'Microphone unavailable on this device.';
          });
        }
        return;
      }

      setState(() {
        _isVoiceListening = true;
        _spokenPreview = 'Listening... say e.g. "Coffee 7.50"';
      });

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords.trim();
          final amountMatch = RegExp(r'(\d+(?:\.\d{1,2})?)').firstMatch(words);
          setState(() {
            _spokenPreview = words;
            if (amountMatch != null) {
              _amountText = amountMatch.group(1)!;
            }
            final cleanTitle = words
                .replaceAll(RegExp(r'(\$?\d+(?:\.\d{1,2})?)'), '')
                .trim();
            if (cleanTitle.isNotEmpty) {
              _titleController.text = cleanTitle;
            }
          });
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isVoiceListening = false;
          _spokenPreview = 'Could not access microphone.';
        });
      }
    }
  }

  void _save() {
    if (_parsedAmount <= 0) return;
    final category = _selectedCategory;
    if (category == null) {
      setState(() => _categoryError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final note = _locationController.text.trim();

    widget.appState.addExpense(
      title: _titleController.text,
      amount: _parsedAmount,
      category: category,
      note: note,
      splitFriendIds:
          _splitEnabled ? _selectedFriendIds.toList() : [],
      localReceiptPath: _scannedReceipt?.imagePath ?? '',
      groupId: widget.initialGroupId ?? '',
      groupName: widget.initialGroupName ?? '',
    );

    final sym = widget.appState.currencySymbol;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _splitEnabled && _selectedFriendIds.isNotEmpty
              ? 'Saved ${formatCurrency(_parsedAmount, symbol: sym)} split ${_selectedFriendIds.length + 1} ways'
              : 'Saved ${formatCurrency(_parsedAmount, symbol: sym)} expense',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sym = widget.appState.currencySymbol;
    final strings = widget.appState.strings;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final friends = widget.appState.friends;
    final splitCount = _splitEnabled ? _selectedFriendIds.length + 1 : 1;
    final perPerson = splitCount > 1 ? _parsedAmount / splitCount : _parsedAmount;

    return Scaffold(
      backgroundColor: VelocePalette.of(context).background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(3),
                      borderRadius: 999,
                      backgroundColor: VelocePalette.of(context).surface,
                      child: Row(
                        children: [
                          _ModePill(
                            icon: Icons.edit_rounded,
                            label: strings.manualLabel,
                            selected: _entryMode == 0,
                            onTap: () => setState(() => _entryMode = 0),
                          ),
                          _ModePill(
                            icon: Icons.photo_camera_rounded,
                            label: strings.scanLabel,
                            selected: _entryMode == 1,
                            onTap: () => _captureReceipt(ImageSource.camera),
                          ),
                          _ModePill(
                            icon: Icons.mic_rounded,
                            label: strings.voiceLabel,
                            selected: _entryMode == 2,
                            onTap: _toggleVoiceEntry,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_entryMode == 1) ...[
                _ReceiptScanPanel(
                  isScanning: _isScanning,
                  scannedReceipt: _scannedReceipt,
                  scanError: _scanError,
                  showOpenSettings: _showOpenSettings,
                  onTakePhoto: () => _captureReceipt(ImageSource.camera),
                  onPickGallery: () => _captureReceipt(ImageSource.gallery),
                ),
                const SizedBox(height: 12),
              ],

              if (_entryMode == 2) ...[
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 16,
                  backgroundColor: VelocePalette.of(context).surface,
                  child: Row(
                    children: [
                      IconButton.filled(
                        onPressed: _toggleVoiceEntry,
                        icon: Icon(
                          _isVoiceListening
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: _isVoiceListening
                              ? VeloceColors.coral
                              : VeloceColors.electricMint,
                          foregroundColor: _isVoiceListening
                              ? Colors.white
                              : VeloceColors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _spokenPreview.isEmpty
                              ? 'Tap mic and say e.g. "Lunch 24.50"'
                              : _spokenPreview,
                          style: TextStyle(
                            fontSize: 13,
                            color: VelocePalette.of(context).onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // AI Auto-Tagged + Amount display
              Center(
                child: Column(
                  children: [
                    Text(
                      strings.aiAutoTagged,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: VelocePalette.of(context).primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$sym$_amountText',
                      style: VeloceTheme.tabularNumber.copyWith(
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        color: VelocePalette.of(context).onSurface,
                      ),
                    ),
                    if (_splitEnabled && _selectedFriendIds.isNotEmpty)
                      Text(
                        '${formatCurrency(perPerson, symbol: sym)} per person ($splitCount ways)',
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocePalette.of(context).primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Category chips (required)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _categoryError
                      ? 'Please select a category *'
                      : 'Category *',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _categoryError
                        ? VeloceColors.coral
                        : VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ExpenseCategory.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = ExpenseCategory.values[index];
                    final selected = category == _selectedCategory;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(() {
                        _selectedCategory = category;
                        _categoryError = false;
                      }),
                      avatar: Icon(
                        category.icon,
                        size: 16,
                        color: selected
                            ? VeloceColors.onPrimaryContainer
                            : category.color,
                      ),
                      label: Text(strings.categoryLabel(category)),
                      selectedColor: VeloceColors.electricMint,
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? VeloceColors.onPrimaryContainer
                            : VelocePalette.of(context).onSurface,
                      ),
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: strings.titleHint,
                  prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _locationController,
                textCapitalization: TextCapitalization.words,
                onChanged: _onLocationChanged,
                decoration: InputDecoration(
                  hintText: strings.locationHint,
                  prefixIcon:
                      const Icon(Icons.location_on_outlined, size: 20),
                  suffixIcon: IconButton(
                    tooltip: 'Use current location',
                    onPressed: _isLocating ? null : _grabCurrentLocation,
                    icon: (_isLocating || _isSearchingLocation)
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 20),
                  ),
                ),
              ),
              if (_locationSuggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  borderRadius: 14,
                  backgroundColor: VelocePalette.of(context).surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _locationSuggestions.map((addr) {
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.place_outlined,
                          size: 18,
                          color: VelocePalette.of(context).primaryText,
                        ),
                        title: Text(
                          addr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: VelocePalette.of(context).onSurface,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            _locationController.text = addr;
                            _locationSuggestions = const [];
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 10),

              // Split toggle + friend chips
              GlassCard(
                padding: const EdgeInsets.all(10),
                borderRadius: 14,
                backgroundColor: VelocePalette.of(context).surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.group_add_rounded,
                              size: 18,
                              color: VelocePalette.of(context).primaryText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _splitEnabled && _selectedFriendIds.isNotEmpty
                                  ? '${strings.splitBill} · $splitCount ways'
                                  : strings.splitBill,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: VelocePalette.of(context).onSurface,
                              ),
                            ),
                          ],
                        ),
                        Switch.adaptive(
                          value: _splitEnabled,
                          activeTrackColor: VeloceColors.electricMint,
                          onChanged: (val) =>
                              setState(() => _splitEnabled = val),
                        ),
                      ],
                    ),
                    if (_splitEnabled) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: friends.map((friend) {
                          final isSelected =
                              _selectedFriendIds.contains(friend.id);
                          return FilterChip(
                            selected: isSelected,
                            label: Text(friend.name),
                            selectedColor: VeloceColors.electricMint,
                            backgroundColor: VelocePalette.of(context).surfaceHigh,
                            checkmarkColor: VeloceColors.onPrimaryContainer,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? VeloceColors.onPrimaryContainer
                                  : VelocePalette.of(context).onSurface,
                            ),
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedFriendIds.add(friend.id);
                                } else {
                                  _selectedFriendIds.remove(friend.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Numeric keypad
              _NumericKeypad(onKeyTap: _onKeyTap),
              const SizedBox(height: 12),

              FilledButton(
                onPressed: _parsedAmount > 0 ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: VeloceColors.electricMint,
                  foregroundColor: VeloceColors.onPrimaryContainer,
                  disabledBackgroundColor:
                      VeloceColors.electricMint.withValues(alpha: 0.25),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  _parsedAmount > 0
                      ? '${strings.saveExpense} (${formatCurrency(_parsedAmount, symbol: sym)})'
                      : strings.saveExpense,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? VeloceColors.electricMint : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected
                    ? VeloceColors.onPrimaryContainer
                    : VelocePalette.of(context).onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? VeloceColors.onPrimaryContainer
                      : VelocePalette.of(context).onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({required this.onKeyTap});

  final ValueChanged<String> onKeyTap;

  static const _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '.',
    '0',
    'backspace',
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _keys.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.6,
      ),
      itemBuilder: (context, index) {
        final key = _keys[index];
        return Material(
          color: VelocePalette.of(context).surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onKeyTap(key),
            borderRadius: BorderRadius.circular(14),
            child: Center(
              child: key == 'backspace'
                  ? Icon(
                      Icons.backspace_outlined,
                      size: 20,
                      color: VelocePalette.of(context).onSurface,
                    )
                  : Text(
                      key,
                      style: VeloceTheme.tabularNumber.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: VelocePalette.of(context).onSurface,
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _ReceiptScanPanel extends StatelessWidget {
  const _ReceiptScanPanel({
    required this.isScanning,
    required this.scannedReceipt,
    required this.scanError,
    required this.showOpenSettings,
    required this.onTakePhoto,
    required this.onPickGallery,
  });

  final bool isScanning;
  final ScannedReceiptResult? scannedReceipt;
  final String? scanError;
  final bool showOpenSettings;
  final VoidCallback onTakePhoto;
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: VelocePalette.of(context).surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.document_scanner_rounded,
                size: 18,
                color: VelocePalette.of(context).primaryText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Receipt Camera Scan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
              ),
              if (isScanning)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: VeloceColors.electricMint,
                  ),
                ),
            ],
          ),
          if (scanError != null) ...[
            const SizedBox(height: 8),
            Text(
              scanError!,
              style: TextStyle(
                fontSize: 12,
                color: VeloceColors.coral,
              ),
            ),
            if (showOpenSettings)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: openAppSettings,
                  child: Text(
                    'Open App Settings',
                    style: TextStyle(color: VelocePalette.of(context).primaryText),
                  ),
                ),
              ),
          ],
          if (scannedReceipt != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (!kIsWeb)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(scannedReceipt!.imagePath),
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    scannedReceipt!.amount != null
                        ? 'Captured! Detected ${formatCurrency(scannedReceipt!.amount!)}'
                        : 'Photo captured. Verify amount below.',
                    style: TextStyle(
                      fontSize: 12,
                      color: VelocePalette.of(context).primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isScanning ? null : onTakePhoto,
                  icon: Icon(Icons.photo_camera_rounded, size: 16),
                  label: Text(
                    scannedReceipt == null ? 'Open Camera' : 'Retake Photo',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: VeloceColors.electricMint,
                    foregroundColor: VeloceColors.onPrimaryContainer,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: isScanning ? null : onPickGallery,
                icon: Icon(Icons.photo_library_outlined, size: 16),
                label: Text('Gallery'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: VelocePalette.of(context).onSurface,
                  side: BorderSide(
                    color: VelocePalette.of(context).outlineVariant.withValues(alpha: 0.6),
                  ),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
