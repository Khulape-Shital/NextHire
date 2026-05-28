import '../models/resume_template_model.dart';

class ResumeTemplateService {
  static List<ResumeTemplate> getAllTemplates() {
    return ResumeTemplate.values;
  }

  static String getTemplateAsString(ResumeTemplate template) {
    return template.name;
  }

  static ResumeTemplate getTemplateFromString(String value) {
    return ResumeTemplate.values.firstWhere(
      (template) => template.name == value,
      orElse: () => ResumeTemplate.modern,
    );
  }

  // Get template color schemes
  static Map<String, String> getTemplateColors(String templateName) {
    switch (templateName) {
      case 'modern':
        return {
          'primary': '663399', // Purple
          'secondary': 'FF6B6B', // Red
          'text': '333333', // Dark gray
          'lightText': '999999', // Medium gray
        };
      case 'professional':
        return {
          'primary': '003D82', // Dark blue
          'secondary': '666666', // Gray
          'text': '1A1A1A', // Black
          'lightText': '666666', // Medium gray
        };
      case 'minimalist':
        return {
          'primary': '000000', // Black
          'secondary': 'FFFFFF', // White
          'text': '333333', // Dark gray
          'lightText': '999999', // Medium gray
        };
      case 'creative':
        return {
          'primary': 'FF6B9D', // Pink
          'secondary': 'FEC860', // Yellow
          'text': '2C3E50', // Dark slate
          'lightText': '95A5A6', // Light gray
        };
      case 'academic':
        return {
          'primary': '1F497D', // Navy
          'secondary': '44546A', // Gray
          'text': '000000', // Black
          'lightText': '595959', // Dark gray
        };
      default:
        return {
          'primary': '663399',
          'secondary': 'FF6B6B',
          'text': '333333',
          'lightText': '999999',
        };
    }
  }
}
