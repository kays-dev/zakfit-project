// Champ de formulaire : libellé au-dessus, icône, saisie (texte ou secrète), coche quand c'est bon, message d'erreur dessous.

import SwiftUI

struct FormField: View {
    
    let label: String
    var icon: AppImage.Icon?
    let placeholder: String
    @Binding var text: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType?
    var unit: String?
    var isValid = false
    var error: String?
    
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    // Désactivé (lecture seule) : champ estompé et sans bordure, comme l'état « Désactivé » de Figma
    @Environment(\.isEnabled) private var isEnabled
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            Text(label)
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.labelColor)
            
            HStack(spacing: Styles.innerSpacing) {
                
                if let icon {
                    
                    icon.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: iconSize, height: iconSize)
                        .foregroundStyle(Styles.iconColor)
                        .accessibilityHidden(true)
                    
                }
                
                Group {
                    
                    if isSecure {
                        
                        SecureField(placeholder, text: $text)
                        
                    } else {
                        
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboard)
                            .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                            .autocorrectionDisabled()
                        
                    }
                    
                }
                .textContentType(contentType)
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.valueColor)
                .accessibilityLabel(label)
                .accessibilityHint(error ?? "")
                
                if let unit, !text.isEmpty {
                    
                    Text(unit)
                        .zakfitFont(Styles.valueFont)
                        .foregroundStyle(Styles.unitColor)
                    
                }
                
                if isValid {
                    
                    AppImage.Icon.circleCheck.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: iconSize, height: iconSize)
                        .foregroundStyle(Styles.validColor)
                        .accessibilityLabel("Champ correct")
                    
                }
                
            }
            .padding(.horizontal, Styles.horizontalPadding)
            .frame(minHeight: Styles.height)
            .background(Styles.fill, in: RoundedRectangle(cornerRadius: Styles.radius))
            .overlay(RoundedRectangle(cornerRadius: Styles.radius).stroke(isEnabled ? Styles.border : .clear, lineWidth: AppToken.Border.thin))
            .opacity(isEnabled ? 1 : Styles.disabledOpacity)
            
            if let error {
                
                Text(error)
                    .zakfitFont(Styles.errorFont)
                    .foregroundStyle(Styles.errorColor)
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let innerSpacing = AppToken.Spacing.s
    static let horizontalPadding = AppToken.Spacing.l
    static let height = AppToken.Size.field
    static let radius = AppToken.Radius.field
    static let labelFont = AppFont.Text.subhead
    static let labelColor = AppColor.Text.secondary
    static let valueFont = AppFont.Text.body
    static let valueColor = AppColor.Text.primary
    static let unitColor = AppColor.Text.secondary
    static let iconColor = AppColor.Text.secondary
    static let validColor = AppColor.Status.successBase
    static let fill = AppColor.Field.fill
    static let border = AppColor.Border.field
    static let errorFont = AppFont.Text.footnote
    static let errorColor = AppColor.Status.dangerText
    static let disabledOpacity = AppToken.Opacity.disabled
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        FormField(label: "Prénom", icon: .user, placeholder: "Ton prénom", text: .constant("Kayla"), isValid: true)
        FormField(label: "E-mail", icon: .mail, placeholder: "nom@exemple.fr", text: .constant("kayla@"), keyboard: .emailAddress, error: "Indique une adresse e-mail valide.")
        FormField(label: "E-mail", icon: .mail, placeholder: "nom@exemple.fr", text: .constant("kayla@zakfit.app"))
            .disabled(true)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
