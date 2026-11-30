//key is put in on build, so the key isn't on GitHub.
const String aeroDataBoxKey = String.fromEnvironment('AERODATABOX_KEY'); 
//use mock data if there is no key
bool get useMockData => aeroDataBoxKey.isEmpty;