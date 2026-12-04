import 'enums.dart';

/// Countries the app supports. Mirrors public.countries in the database
/// (supabase/migrations/*_countries_currency.sql) — keep both in sync.
/// A vendor's bids are priced in the vendor's country currency.
class Country {
  final String code; // ISO 3166-1 alpha-2
  final String name;
  final String flag;
  final String dialCode; // digits only
  final String currency; // ISO 4217
  final String symbol;
  final List<String> cities;

  const Country(this.code, this.name, this.flag, this.dialCode, this.currency, this.symbol, this.cities);

  String get label => '$flag  $name';
  String get phoneHint => code == 'PK' ? '03XX XXXXXXX' : '+$dialCode …';
}

const kCountries = <Country>[
  Country('PK', 'Pakistan', '🇵🇰', '92', 'PKR', 'Rs', kCities),
  Country('AE', 'United Arab Emirates', '🇦🇪', '971', 'AED', 'AED',
      ['Dubai', 'Abu Dhabi', 'Sharjah', 'Ajman', 'Ras Al Khaimah', 'Fujairah', 'Al Ain']),
  Country('SA', 'Saudi Arabia', '🇸🇦', '966', 'SAR', 'SAR',
      ['Riyadh', 'Jeddah', 'Dammam', 'Makkah', 'Madinah', 'Khobar', 'Taif']),
  Country('QA', 'Qatar', '🇶🇦', '974', 'QAR', 'QAR', ['Doha', 'Al Rayyan', 'Al Wakrah']),
  Country('OM', 'Oman', '🇴🇲', '968', 'OMR', 'OMR', ['Muscat', 'Salalah', 'Sohar', 'Nizwa']),
  Country('KW', 'Kuwait', '🇰🇼', '965', 'KWD', 'KWD', ['Kuwait City', 'Hawalli', 'Farwaniya', 'Ahmadi']),
  Country('BH', 'Bahrain', '🇧🇭', '973', 'BHD', 'BHD', ['Manama', 'Muharraq', 'Riffa']),
  Country('GB', 'United Kingdom', '🇬🇧', '44', 'GBP', '£',
      ['London', 'Birmingham', 'Manchester', 'Bradford', 'Leeds', 'Glasgow']),
  Country('US', 'United States', '🇺🇸', '1', 'USD', '\$',
      ['New York', 'Houston', 'Chicago', 'Los Angeles', 'Dallas', 'Atlanta']),
  Country('CA', 'Canada', '🇨🇦', '1', 'CAD', 'C\$', ['Toronto', 'Mississauga', 'Vancouver', 'Calgary', 'Montreal']),
  Country('NG', 'Nigeria', '🇳🇬', '234', 'NGN', '₦', ['Lagos', 'Abuja', 'Kano', 'Port Harcourt', 'Ibadan']),
];

Country countryOf(String? code) =>
    kCountries.firstWhere((c) => c.code == code, orElse: () => kCountries.first);

/// Symbol for a currency code ("PKR" -> "Rs"); unknown codes show the code.
String currencySymbol(String? currency) {
  for (final c in kCountries) {
    if (c.currency == currency) return c.symbol;
  }
  return currency ?? kCurrencySymbol;
}
