class MepsScript {
  const MepsScript({
    required this.scriptId,
    required this.internalName,
    required this.displayName,
    required this.isBidirectional,
    required this.isRtl,
    required this.isCharacterSpaced,
    required this.isCharacterBreakable,
    required this.supportsCodeNames,
    required this.hasSystemDigits,
  });

  final int scriptId;
  final String internalName;
  final String displayName;

  final bool isBidirectional;
  final bool isRtl;

  final bool isCharacterSpaced;
  final bool isCharacterBreakable;

  final bool supportsCodeNames;
  final bool hasSystemDigits;
}