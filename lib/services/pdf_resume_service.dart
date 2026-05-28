import 'dart:typed_data';
import 'dart:ui' show Size, Rect, Offset;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../models/resume_model.dart';
import 'resume_template_service.dart';

class PdfResumeService {
  static Future<Uint8List> generateResumePdf(ResumeModel resume) async {
    // Route to the appropriate template generator based on template type
    switch (resume.templateType) {
      case 'professional':
        return _generateProfessionalTemplate(resume);
      case 'minimalist':
        return _generateMinimalistTemplate(resume);
      case 'creative':
        return _generateCreativeTemplate(resume);
      case 'academic':
        return _generateAcademicTemplate(resume);
      case 'modern':
      default:
        return _generateModernTemplate(resume);
    }
  }

  // Modern Template with accent colors
  static Future<Uint8List> _generateModernTemplate(ResumeModel resume) async {
    // Create a new PDF document
    final PdfDocument document = PdfDocument();
    
    // Add a page
    final PdfPage page = document.pages.add();
    final PdfGraphics graphics = page.graphics;
    final Size pageSize = page.getClientSize();
    
    final colors = ResumeTemplateService.getTemplateColors('modern');
    final primaryColor = PdfColor(
      int.parse(colors['primary']!.substring(0, 2), radix: 16),
      int.parse(colors['primary']!.substring(2, 4), radix: 16),
      int.parse(colors['primary']!.substring(4, 6), radix: 16),
    );
    
    // Define fonts
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 28, style: PdfFontStyle.bold);
    final PdfFont sectionFont = PdfStandardFont(PdfFontFamily.helvetica, 13, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
    final PdfFont smallFont = PdfStandardFont(PdfFontFamily.helvetica, 9);
    final PdfFont boldFont = PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
    
    final PdfColor textColor = PdfColor(51, 51, 51);
    final PdfColor lightGray = PdfColor(128, 128, 128);
    
    double yPosition = 0;
    const double margin = 40;
    const double contentWidth = 515;
    
    // Header - Name
    graphics.drawString(
      resume.fullName.toUpperCase(),
      headerFont,
      brush: PdfSolidBrush(primaryColor),
      bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 35),
    );
    yPosition += 40;
    
    // Contact Info Line
    String contactInfo = resume.email;
    if (resume.phone.isNotEmpty) {
      if (contactInfo.isNotEmpty) contactInfo += '  •  ';
      contactInfo += resume.phone;
    }
    if (resume.address.isNotEmpty) {
      if (contactInfo.isNotEmpty) contactInfo += '  •  ';
      contactInfo += resume.address;
    }
    
    graphics.drawString(
      contactInfo,
      smallFont,
      brush: PdfSolidBrush(lightGray),
      bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 12),
    );
    yPosition += 16;
    
    // Social Links
    String socialLinks = '';
    if (resume.linkedIn != null && resume.linkedIn!.isNotEmpty) socialLinks += 'LinkedIn: ${resume.linkedIn}  ';
    if (resume.github != null && resume.github!.isNotEmpty) socialLinks += 'GitHub: ${resume.github}';
    
    if (socialLinks.isNotEmpty) {
      graphics.drawString(socialLinks, smallFont, brush: PdfSolidBrush(lightGray),
          bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 12));
      yPosition += 20;
    }
    
    // Divider
    graphics.drawLine(PdfPen(primaryColor, width: 1.5), Offset(margin, yPosition), Offset(pageSize.width - margin, yPosition));
    yPosition += 12;
    
    // Professional Summary
    if (resume.summary.isNotEmpty) {
      yPosition = _drawModernSection(graphics, 'SUMMARY', yPosition, margin, sectionFont, primaryColor);
      yPosition = _drawWrappedText(graphics, resume.summary, yPosition, margin, contentWidth, normalFont, textColor);
      yPosition += 8;
    }
    
    // Experience
    if (resume.experience.isNotEmpty) {
      yPosition = _drawModernSection(graphics, 'EXPERIENCE', yPosition, margin, sectionFont, primaryColor);
      for (var exp in resume.experience) {
        _drawJobEntry(graphics, exp, yPosition, margin, boldFont, smallFont, normalFont, textColor, lightGray, contentWidth);
        yPosition += 65;
      }
    }
    
    // Education
    if (resume.education.isNotEmpty) {
      yPosition = _drawModernSection(graphics, 'EDUCATION', yPosition, margin, sectionFont, primaryColor);
      for (var edu in resume.education) {
        graphics.drawString(edu.degree, boldFont, brush: PdfSolidBrush(textColor),
            bounds: Rect.fromLTWH(margin, yPosition, contentWidth * 0.7, 12));
        graphics.drawString('${edu.startDate} - ${edu.endDate}', smallFont, brush: PdfSolidBrush(lightGray),
            bounds: Rect.fromLTWH(margin + contentWidth * 0.65, yPosition, contentWidth * 0.35, 12),
            format: PdfStringFormat(alignment: PdfTextAlignment.right));
        yPosition += 15;
        graphics.drawString(edu.institution, normalFont, brush: PdfSolidBrush(lightGray),
            bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
        yPosition += 18;
      }
    }
    
    // Skills
    if (resume.skills.isNotEmpty) {
      yPosition = _drawModernSection(graphics, 'SKILLS', yPosition, margin, sectionFont, primaryColor);
      String skillsText = resume.skills.join('  •  ');
      yPosition = _drawWrappedText(graphics, skillsText, yPosition, margin, contentWidth, normalFont, textColor);
    }
    
    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // Professional Template - Traditional formal layout
  static Future<Uint8List> _generateProfessionalTemplate(ResumeModel resume) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();
    final PdfGraphics graphics = page.graphics;
    
    final colors = ResumeTemplateService.getTemplateColors('professional');
    final primaryColor = PdfColor(0, 61, 130); // Dark blue
    
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 22, style: PdfFontStyle.bold);
    final PdfFont sectionFont = PdfStandardFont(PdfFontFamily.helvetica, 11, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 9);
    
    final PdfColor textColor = PdfColor(26, 26, 26);
    final PdfColor lightGray = PdfColor(102, 102, 102);
    
    double yPosition = 40;
    const double margin = 40;
    const double contentWidth = 515;
    
    // Header
    graphics.drawString(resume.fullName, headerFont, brush: PdfSolidBrush(primaryColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 25));
    yPosition += 28;
    
    // Contact info
    String contact = '${resume.email} | ${resume.phone}';
    graphics.drawString(contact, normalFont, brush: PdfSolidBrush(lightGray),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
    yPosition += 18;
    
    // Summary
    if (resume.summary.isNotEmpty) {
      yPosition = _drawProfessionalSection(graphics, 'PROFESSIONAL SUMMARY', yPosition, margin, sectionFont, primaryColor);
      yPosition = _drawWrappedText(graphics, resume.summary, yPosition, margin, contentWidth, normalFont, textColor);
      yPosition += 8;
    }
    
    // Experience
    if (resume.experience.isNotEmpty) {
      yPosition = _drawProfessionalSection(graphics, 'PROFESSIONAL EXPERIENCE', yPosition, margin, sectionFont, primaryColor);
      for (var exp in resume.experience) {
        graphics.drawString(exp.jobTitle, PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold),
            brush: PdfSolidBrush(textColor), bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
        yPosition += 12;
        graphics.drawString('${exp.company}${exp.location.isNotEmpty ? ", " + exp.location : ""}', normalFont,
            brush: PdfSolidBrush(lightGray), bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 10));
        yPosition += 12;
        for (var resp in exp.responsibilities.take(3)) {
          graphics.drawString('• $resp', normalFont, brush: PdfSolidBrush(textColor),
              bounds: Rect.fromLTWH(margin + 10, yPosition, contentWidth - 10, 11));
          yPosition += 12;
        }
        yPosition += 5;
      }
    }
    
    // Education
    if (resume.education.isNotEmpty) {
      yPosition = _drawProfessionalSection(graphics, 'EDUCATION', yPosition, margin, sectionFont, primaryColor);
      for (var edu in resume.education) {
        graphics.drawString('${edu.degree} in ${edu.fieldOfStudy}', PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold),
            brush: PdfSolidBrush(textColor), bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
        yPosition += 12;
        graphics.drawString(edu.institution, normalFont, brush: PdfSolidBrush(lightGray),
            bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 10));
        yPosition += 14;
      }
    }
    
    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // Minimalist Template - Simple and clean
  static Future<Uint8List> _generateMinimalistTemplate(ResumeModel resume) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();
    final PdfGraphics graphics = page.graphics;
    
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 20, style: PdfFontStyle.bold);
    final PdfFont sectionFont = PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 9);
    
    final PdfColor textColor = PdfColor(51, 51, 51);
    
    double yPosition = 40;
    const double margin = 50;
    const double contentWidth = 495;
    
    // Simple header
    graphics.drawString(resume.fullName, headerFont, brush: PdfSolidBrush(textColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 20));
    yPosition += 25;
    
    graphics.drawString(resume.email + (resume.phone.isNotEmpty ? ' • ' + resume.phone : ''), normalFont,
        brush: PdfSolidBrush(textColor), bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 10));
    yPosition += 20;
    
    // All sections in minimalist style
    if (resume.summary.isNotEmpty) {
      yPosition = _drawMinimalistSection(graphics, 'Summary', yPosition, margin, sectionFont);
      yPosition = _drawWrappedText(graphics, resume.summary, yPosition, margin, contentWidth, normalFont, textColor);
      yPosition += 10;
    }
    
    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // Creative Template - Colorful design
  static Future<Uint8List> _generateCreativeTemplate(ResumeModel resume) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();
    final PdfGraphics graphics = page.graphics;
    
    final colors = ResumeTemplateService.getTemplateColors('creative');
    final primaryColor = PdfColor(255, 107, 157); // Pink
    
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 26, style: PdfFontStyle.bold);
    final PdfFont sectionFont = PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 9);
    
    final PdfColor textColor = PdfColor(44, 62, 80);
    
    double yPosition = 40;
    const double margin = 35;
    const double contentWidth = 525;
    
    // Colorful header
    graphics.drawRectangle(pen: PdfPen(primaryColor, width: 3), brush: null,
        bounds: Rect.fromLTWH(margin - 5, yPosition - 5, contentWidth + 10, 35));
    graphics.drawString(resume.fullName, headerFont, brush: PdfSolidBrush(primaryColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 30));
    yPosition += 40;
    
    graphics.drawString(resume.email, normalFont, brush: PdfSolidBrush(textColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 10));
    yPosition += 15;
    
    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // Academic Template - Detailed format
  static Future<Uint8List> _generateAcademicTemplate(ResumeModel resume) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();
    final PdfGraphics graphics = page.graphics;
    
    final PdfColor primaryColor = PdfColor(31, 73, 125); // Navy
    
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 24, style: PdfFontStyle.bold);
    final PdfFont sectionFont = PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
    
    final PdfColor textColor = PdfColor(0, 0, 0);
    final PdfColor lightGray = PdfColor(89, 89, 89);
    
    double yPosition = 40;
    const double margin = 40;
    const double contentWidth = 515;
    
    // Academic header
    graphics.drawString(resume.fullName.toUpperCase(), headerFont, brush: PdfSolidBrush(primaryColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 28));
    yPosition += 33;
    
    graphics.drawLine(PdfPen(primaryColor, width: 1), Offset(margin, yPosition), Offset(margin + contentWidth, yPosition));
    yPosition += 12;
    
    // Contact
    String contact = resume.email;
    if (resume.phone.isNotEmpty) contact += ' | ' + resume.phone;
    graphics.drawString(contact, normalFont, brush: PdfSolidBrush(lightGray),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
    yPosition += 18;
    
    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // Helper methods
  static double _drawModernSection(
    PdfGraphics graphics,
    String title,
    double yPosition,
    double margin,
    PdfFont font,
    PdfColor color,
  ) {
    graphics.drawString(title, font, brush: PdfSolidBrush(color),
        bounds: Rect.fromLTWH(margin, yPosition, 515, 14));
    graphics.drawLine(PdfPen(color, width: 1), Offset(margin, yPosition + 16), Offset(margin + 100, yPosition + 16));
    return yPosition + 22;
  }

  static double _drawProfessionalSection(
    PdfGraphics graphics,
    String title,
    double yPosition,
    double margin,
    PdfFont font,
    PdfColor color,
  ) {
    graphics.drawString(title, font, brush: PdfSolidBrush(color),
        bounds: Rect.fromLTWH(margin, yPosition, 515, 12));
    graphics.drawLine(PdfPen(color, width: 2), Offset(margin, yPosition + 14), Offset(margin + 515, yPosition + 14));
    return yPosition + 20;
  }

  static double _drawMinimalistSection(
    PdfGraphics graphics,
    String title,
    double yPosition,
    double margin,
    PdfFont font,
  ) {
    graphics.drawString(title.toUpperCase(), font, brush: PdfSolidBrush(PdfColor(0, 0, 0)),
        bounds: Rect.fromLTWH(margin, yPosition, 495, 11));
    return yPosition + 16;
  }

  static void _drawJobEntry(
    PdfGraphics graphics,
    dynamic exp,
    double yPosition,
    double margin,
    PdfFont boldFont,
    PdfFont smallFont,
    PdfFont normalFont,
    PdfColor textColor,
    PdfColor lightGray,
    double contentWidth,
  ) {
    graphics.drawString(exp.jobTitle, boldFont, brush: PdfSolidBrush(textColor),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth * 0.65, 12));
    graphics.drawString('${exp.startDate} - ${exp.isCurrentJob ? "Present" : exp.endDate}', smallFont,
        brush: PdfSolidBrush(lightGray),
        bounds: Rect.fromLTWH(margin + contentWidth * 0.65, yPosition, contentWidth * 0.35, 12),
        format: PdfStringFormat(alignment: PdfTextAlignment.right));
    yPosition += 14;
    graphics.drawString(exp.company + (exp.location.isNotEmpty ? ', ' + exp.location : ''), normalFont,
        brush: PdfSolidBrush(lightGray),
        bounds: Rect.fromLTWH(margin, yPosition, contentWidth, 11));
  }
  
  static double _drawSection(
    PdfGraphics graphics,
    String title,
    double yPosition,
    double margin,
    PdfFont font,
    PdfColor color,
  ) {
    graphics.drawString(
      title,
      font,
      brush: PdfSolidBrush(color),
      bounds: Rect.fromLTWH(margin, yPosition, 515, 20),
    );
    return yPosition + 25;
  }
  
  static double _drawWrappedText(
    PdfGraphics graphics,
    String text,
    double yPosition,
    double margin,
    double width,
    PdfFont font,
    PdfColor color,
  ) {
    final PdfStringFormat format = PdfStringFormat();
    format.lineSpacing = 5;
    
    // Calculate text height
    final Size textSize = font.measureString(
      text,
      format: format,
      layoutArea: Size(width, 1000),
    );
    
    graphics.drawString(
      text,
      font,
      brush: PdfSolidBrush(color),
      bounds: Rect.fromLTWH(margin, yPosition, width, textSize.height + 10),
      format: format,
    );
    
    return yPosition + textSize.height + 5;
  }
}
