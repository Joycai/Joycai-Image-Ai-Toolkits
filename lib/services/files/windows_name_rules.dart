/// Windows component rules shared by file and folder names. The caller
/// decides whether to trim the input or reject a trailing dot or space.
abstract final class WindowsNameRules {
  static const String illegalChars = r'<>:"/\|?*';

  static const Set<String> _devices = {
    'CON',
    'PRN',
    'AUX',
    'NUL',
    'COM1',
    'COM2',
    'COM3',
    'COM4',
    'COM5',
    'COM6',
    'COM7',
    'COM8',
    'COM9',
    'LPT1',
    'LPT2',
    'LPT3',
    'LPT4',
    'LPT5',
    'LPT6',
    'LPT7',
    'LPT8',
    'LPT9',
  };

  /// A device name remains reserved even with one or more extensions.
  static bool isReserved(String name) => _devices.contains(name.split('.').first.toUpperCase());
}
