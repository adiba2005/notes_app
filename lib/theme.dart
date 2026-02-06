import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Helper to convert hex string to Color safely
Color hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex'; // Add opacity if missing
  return Color(int.parse(hex, radix: 16));
}

class AppThemes {
  static final List<Map<String, dynamic>> themes = [
    {
      'name': 'Lemonade',
      'background': '#FFFACD', 
      'comment': '#92E5E7', 
      'currentLine': '#E0EEC6', 
      'green': '#92FF99', 
      'yellow': '#FFEA00', 
      'pink': '#FF99AA', 
      'light_green': '#A7D9A4', 
      'primary_text': Colors.black87, 
      'secondary_text': '#6B8E23', 
      'button': '#FFEA00', 
      'text_on_button': Colors.black, 
      'card': '#FFF9C6', 
      'icon': Colors.black87, 
    },
    {
      'name': 'Ocean Sand',
      'background': '#F8F3EA', // Light cream from top-left
      'primary': '#0B1957',    // Navy blue from top-right
      'accent': '#9ECCFA',     // Sky blue from bottom-left
      'card': '#E6D8C7',       // Sand tan from bottom-right
      'comment': '#9ECCFA', 
      'currentLine': '#E6D8C7', 
      'primary_text': Color(0xFF0B1957), 
      'secondary_text': Color(0xFF4A4A4A), 
      'button': '#0B1957', 
      'text_on_button': Colors.white, 
      'icon': Color(0xFF0B1957), 
    },
  ];

  static Map<String, Color> getThemeByName(String name) {
    final theme = themes.firstWhere(
      (t) => t['name'] == name,
      orElse: () => themes.first, 
    );

    final Map<String, Color> colorMap = {};

    theme.forEach((key, value) {
      if (key == 'name') return; 
      if (value is Color) {
        colorMap[key] = value;
      } else if (value is String && value.startsWith('#')) {
        colorMap[key] = hexToColor(value);
      }
    });

    return colorMap;
  }

  static Future<void> saveThemePreference(String themeName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_theme', themeName);
  }

  static Future<String> loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_theme') ?? 'Lemonade';
  }
}