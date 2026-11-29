bool installIsStandalone() => true; // native app: nothing to install
String installPlatform() => 'native';
bool installCanPrompt() => false;
bool installPrompt() => false;
void installOpen(String url) {}
