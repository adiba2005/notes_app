import 'package:flutter/material.dart';

// Helper to convert hex string to Color safely
Color hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex'; // Add opacity if missing
  return Color(int.parse(hex, radix: 16));
}

class AppThemes {
  static final List<Map<String, dynamic>> themes = [
    {
      'name': 'Dracula',
      'background': '#282A36',
      'comment': '#6272A4',
      'currentLine': '#44475A', // App Bar/Search Fill
      'red': '#FF5555',
      'orange': '#FFB86C',
      'yellow': '#F1FA8C',
      'green': '#50FA7B',
      'cyan': '#8BE9FD',
      'pink': '#FF79C6',
      'purple': '#BD93F9',
      'primary_text': Colors.white,
      'secondary_text': '#BD93F9', // Use a theme color for accents
      'button': '#FF79C6',
      'text_on_button': Colors.black, // High contrast text for the bright button
      'card': '#44475A', // Note Card background
      'icon': Colors.white, // Default icon color for dark themes
    },
    {
      'name': 'Lemonade',
      'background': '#FFFACD', // Slightly less intense yellow-white
      'comment': '#92E5E7', 
      'currentLine': '#E0EEC6', // A light, muted green for app bar/search
      'green': '#92FF99', 
      'yellow': '#FFEA00', // Brighter yellow for emphasis
      'pink': '#FF99AA', 
      'light_green': '#A7D9A4', // New light green for secondary text/accents
      'primary_text': Colors.black87, // Dark text for light background
      'secondary_text': '#6B8E23', // Olive Green for better contrast and a green touch
      'button': '#FFEA00', // Brighter yellow button
      'text_on_button': Colors.black, // Dark text on yellow button
      'card': '#FFF9C6', // Slightly darker than background
      'icon': Colors.black87, // Dark icon color for light themes
    },
    {
      'name': 'Retro',
      'background': '#F0EECD', // Blonde Beauty
      'comment': '#584632', 
      'currentLine': '#138C82', // App Bar (Porcelain Green)
      'orange': '#F19C33', 
      'red': '#D94B25', 
      'gold': '#FFD700', 
      'primary_text': Colors.black,
      'secondary_text': '#D94B25', // Red accent
      'button': '#F19C33', // Orange button
      'text_on_button': Colors.white, // White text on orange button
      'card': '#FFF1C1', // Light card color
      'icon': Colors.white, // White icons on dark app bar
    },
    {
      'name': 'Mint Chocolate',
      'background': '#BFFCE6', // White Mint
      'comment': '#4D2B25', 
      'currentLine': '#734941', // Dark Espresso App Bar
      'mintGreen': '#65DCB4', 
      'lime': '#6EFFAC', 
      'cream': '#FFFDD0', 
      'primary_text': Colors.brown.shade800, // Dark brown text
      'secondary_text': '#4D2B25', // Rich Cocoa accent
      'button': '#65DCB4', // Mint Green button
      'text_on_button': Colors.black, // Black text on mint button
      'card': '#E7FFF4', // Light mint card
      'icon': Colors.white, // White icons on dark brown app bar
    },
  ];

  // Safely convert the selected theme into Map<String, Color>
  static Map<String, Color> getThemeByName(String name) {
    final theme = themes.firstWhere(
      (t) => t['name'] == name,
      orElse: () => themes.first,
    );

    final Map<String, Color> colorMap = {};

    theme.forEach((key, value) {
      if (key == 'name') return; // Skip non-color
      if (key == 'primary_text' || key == 'secondary_text' || key == 'text_on_button' || key == 'icon') {
        if (value is Color) {
          colorMap[key] = value;
        } else if (value is String && value.startsWith('#')) {
          colorMap[key] = hexToColor(value);
        }
      } 
      else if (value is String && value.startsWith('#')) {
        colorMap[key] = hexToColor(value);
      }
    });

    return colorMap;
  }
}