enum Flavor {
  tega,
  crealab,
}

class F {
  static Flavor? appFlavor;

  static String get name => appFlavor?.name ?? '';

  static String get title {
    switch (appFlavor) {
      case Flavor.tega:
        return 'Kupfer Iot';
      case Flavor.crealab:
        return 'Crealab Iot';
      default:
        return 'title';
    }
  }

}
