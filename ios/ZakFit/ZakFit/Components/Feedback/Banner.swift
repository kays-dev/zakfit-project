// Encadré d'un formulaire (composant Banner) : un titre et ce qu'il faut faire, en ton Danger (erreur, fond rouge pâle) ou Avertissement (fond jaune-orangé pâle).

import SwiftUI

struct Banner: View {
    
    // Tons du composant Banner de Figma utilisés par l'app
    enum Tone {
        
        case warning, danger
        
    }
    
    let title: String
    let message: String
    var tone: Tone = .danger
    
    var body: some View {
        
        HStack(alignment: .top, spacing: Styles.spacing) {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: Styles.icon, height: Styles.icon)
                .foregroundStyle(titleColor)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(titleColor)
                
                Text(message)
                    .zakfitFont(Styles.messageFont)
                    .foregroundStyle(titleColor)
                
            }
            
            Spacer(minLength: 0)
            
        }
        .padding(Styles.padding)
        .background(fill, in: RoundedRectangle(cornerRadius: Styles.radius))
        .accessibilityElement(children: .combine)
        // VoiceOver annonce l'encadré dès qu'il apparaît
        .onAppear {
            
            AccessibilityNotification.Announcement("\(title). \(message)").post()
            
        }
        
    }
    
    private var icon: AppImage.Icon {
        
        tone == .warning ? .triangleAlert : .circleExclamationPoint
        
    }
    
    private var titleColor: Color {
        
        tone == .warning ? Styles.warningText : Styles.dangerText
        
    }
    
    private var fill: Color {
        
        tone == .warning ? Styles.warningFill : Styles.dangerFill
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.l
    static let radius = AppToken.Radius.m
    static let icon = AppToken.Size.iconSmall
    static let titleFont = AppFont.Text.subhead
    static let messageFont = AppFont.Text.footnote
    static let dangerText = AppColor.Status.dangerSoftText
    static let dangerFill = AppColor.Status.dangerSoftFill
    static let warningText = AppColor.Status.warningSoftText
    static let warningFill = AppColor.Status.warningSoftFill
    
}

#Preview {
    
    VStack {
        
        Banner(title: "Identifiants invalides", message: "Vérifie ton e-mail et ton mot de passe.")
        Banner(title: "Mode automatique indisponible", message: "Il manque à ton profil : date de naissance, taille.", tone: .warning)
        
    }
    .padding()
    .background(AppColor.Background.base)
    
}
