enum ResumeTemplate {
  modern,
  professional,
  minimalist,
  creative,
  academic,
}

extension ResumeTemplateExtension on ResumeTemplate {
  String get displayName {
    switch (this) {
      case ResumeTemplate.modern:
        return 'Modern';
      case ResumeTemplate.professional:
        return 'Professional';
      case ResumeTemplate.minimalist:
        return 'Minimalist';
      case ResumeTemplate.creative:
        return 'Creative';
      case ResumeTemplate.academic:
        return 'Academic';
    }
  }

  String get description {
    switch (this) {
      case ResumeTemplate.modern:
        return 'Clean, contemporary design with accent colors and modern typography';
      case ResumeTemplate.professional:
        return 'Traditional & formal layout perfect for corporate interviews';
      case ResumeTemplate.minimalist:
        return 'Simple, elegant design focusing on content with minimal styling';
      case ResumeTemplate.creative:
        return 'Colorful design suitable for creative roles and portfolios';
      case ResumeTemplate.academic:
        return 'Detailed format designed for academic and research positions';
    }
  }

  String get iconEmoji {
    switch (this) {
      case ResumeTemplate.modern:
        return '✨';
      case ResumeTemplate.professional:
        return '📊';
      case ResumeTemplate.minimalist:
        return '◼️';
      case ResumeTemplate.creative:
        return '🎨';
      case ResumeTemplate.academic:
        return '📚';
    }
  }
}
