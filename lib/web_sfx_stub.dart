bool webSfxAvailable() => false;
void webSfxLoad(List<String> names) {}
bool webSfxPlay(String name, double volume) => false;
void onPageVisibility(void Function(bool hidden) cb) {}
void webBgmLoad() {}
bool webBgmPlay(double volume, {bool restart = false}) => false;
void webBgmPause() {}
void webBgmVolume(double volume) {}
