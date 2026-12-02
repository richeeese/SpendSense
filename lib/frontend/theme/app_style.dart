enum SpendSenseStyle {
  emeraldGlass(
    id: 'emerald_glass',
    name: 'Emerald Glass',
    tagline: 'Deep emerald & luminous frosted mint',
  ),
  limeAura(
    id: 'lime_aura',
    name: 'Lime Aura',
    tagline: 'Dark forest canopy & crisp lime accents',
  ),
  forestLedger(
    id: 'forest_ledger',
    name: 'Forest Ledger',
    tagline: 'Warm sage canvas & classic forest green',
  ),
  mintyMascot(
    id: 'minty_mascot',
    name: 'Minty Fresh',
    tagline: 'Bright leafy green & soft cream surfaces',
  );

  const SpendSenseStyle({
    required this.id,
    required this.name,
    required this.tagline,
  });

  final String id;
  final String name;
  final String tagline;
}
