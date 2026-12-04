// Mock data for vehicle and parts selection

final mockMakes = [
  'Suzuki',
  'Daihatsu',
  'Changan',
  'MG',
  'Toyota',
  'Honda',
  'BMW',
  'Mercedes',
  'Ford',
  'Nissan',
  'Hyundai',
  'Kia',
  'Lexus',
  'Mazda',
  'Volkswagen',
  'Peugeot',
  'Audi',
  'Volvo',
  'Chevrolet',
];

final mockModels = {
  'Suzuki': ['Mehran', 'Alto', 'Cultus', 'Wagon R', 'Swift', 'Bolan', 'Every'],
  'Daihatsu': ['Cuore', 'Mira', 'Move', 'Hijet'],
  'Changan': ['Alsvin', 'Karvaan', 'Oshan X7'],
  'MG': ['HS', 'ZS', 'MG 5'],
  'Toyota': ['Corolla', 'Yaris', 'Hilux', 'Fortuner', 'Prado', 'Land Cruiser', 'Camry', 'Aqua', 'Prius', 'Vitz'],
  'Honda': ['Civic', 'City', 'BR-V', 'HR-V', 'Accord', 'CR-V', 'Jazz', 'Vezel'],
  'BMW': ['3 Series', '5 Series', 'X5', 'X3', '7 Series', 'Z4'],
  'Mercedes': ['C-Class', 'E-Class', 'GLE', 'GLC', 'S-Class', 'A-Class'],
  'Ford': ['Focus', 'Mustang', 'Ranger', 'F-150', 'Fusion', 'Edge'],
  'Nissan': ['Altima', 'Maxima', 'Rogue', 'Sentra', 'Pathfinder', 'Titan'],
  'Hyundai': ['Elantra', 'Santa Fe', 'Tucson', 'Ioniq', 'Venue', 'Kona'],
  'Kia': ['Sportage', 'Sorento', 'K5', 'Niro', 'Seltos', 'Forte'],
  'Lexus': ['RX', 'ES', 'NX', 'IS', 'UX', 'GX'],
  'Mazda': ['CX-5', '3', '6', 'CX-9', 'CX-30', 'MX-5'],
  'Volkswagen': ['Golf', 'Jetta', 'Passat', 'Tiguan', 'Beetle', 'Touareg'],
  'Peugeot': ['308', '3008', '5008', '2008', '208', '508'],
  'Audi': ['A4', 'A6', 'Q5', 'Q7', 'A3', 'TT'],
  'Volvo': ['S90', 'XC90', 'XC60', 'S60', 'V90', 'XC40'],
  'Chevrolet': ['Malibu', 'Traverse', 'Equinox', 'Cruze', 'Silverado', 'Tahoe'],
};

final mockTrims = [
  'Base',
  'LE',
  'SE',
  'XLE',
  'Limited',
  'Premium',
  'Luxury',
  'Sport',
  'SLT',
  'XLT',
  'GT',
  'Turbo',
  'Ti',
  'S',
  'RS',
];

final mockEngines = [
  '1.4L',
  '1.5L',
  '1.6L',
  '1.8L',
  '2.0L',
  '2.2L',
  '2.4L',
  '2.5L',
  '2.8L',
  '3.0L',
  '3.5L',
  '3.6L',
  '4.0L',
  '4.5L',
  '5.0L',
  '5.7L',
  '6.0L',
  '1.4L Turbo',
  '2.0L Turbo',
  '2.5L Turbo',
  '3.0L Turbo',
  'V6',
  'V8',
  'V12',
];

final mockPartSuggestions = [
  // Brake System
  'Brake Pad Set',
  'Brake Rotor',
  'Brake Caliper',
  'Brake Master Cylinder',
  'Brake Fluid',
  'Brake Hose',

  // Engine Parts
  'Air Filter',
  'Oil Filter',
  'Spark Plug',
  'Ignition Coil',
  'Alternator',
  'Starter Motor',
  'Serpentine Belt',
  'Timing Belt',
  'Water Pump',
  'Thermostat',

  // Cooling System
  'Radiator',
  'Cooling Fan',
  'Expansion Tank',
  'Heater Core',
  'A/C Compressor',
  'Condenser',

  // Electrical
  'Battery',
  'Alternator',
  'Starter',
  'Headlight Bulb',
  'Tail Light',
  'Dashboard Light',
  'Wiper Blade',
  'Door Lock Motor',

  // Suspension
  'Shock Absorber',
  'Strut Assembly',
  'Control Arm',
  'Ball Joint',
  'Tie Rod',
  'Sway Bar',
  'Spring',

  // Transmission
  'Transmission Fluid',
  'Transmission Filter',
  'Transmission Mount',

  // Exhaust
  'Muffler',
  'Exhaust Pipe',
  'Catalytic Converter',
  'Oxygen Sensor',

  // Fuel System
  'Fuel Pump',
  'Fuel Filter',
  'Fuel Injector',
  'Fuel Tank',

  // Interior
  'Seat Cover',
  'Floor Mat',
  'Headliner',
  'Door Panel',
  'Carpet',

  // Exterior
  'Bumper Cover',
  'Fender',
  'Door Handle',
  'Window Regulator',
  'Weatherstrip',
  'Grille',
];

// Generate years from 1900 to current year
List<int> generateYearsList() {
  final currentYear = DateTime.now().year;
  return List<int>.generate(currentYear - 1900 + 1, (i) => currentYear - i);
}

final mockYears = generateYearsList();
