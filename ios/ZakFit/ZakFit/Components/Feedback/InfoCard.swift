// Encart d'information (icône « i », titre en gras, texte) : objectif de départ de l'onboarding, conseils ; lien d'action et croix facultatifs (« Affine ton objectif » du Résumé).

import SwiftUI

struct InfoCard: View {
    
    let title: String
    let message: String
    var actionTitle: String?
    var onAction: (() -> Void)?
    // Croix en haut à droite : l'encart se masque
    var onClose: (() -> Void)?
    
    @ScaledMetric(relativeTo: .subheadline) private var closeSize = AppToken.Size.iconMini
    
    var body: some View {
        
        HStack(alignment: .top, spacing: Styles.spacing) {
            
            AppImage.Icon.info.image
                .resizable()
                .scaledToFit()
                .frame(width: Styles.icon, height: Styles.icon)
                .foregroundStyle(Styles.titleColor)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(title)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.titleColor)
                
                Text(message)
                    .zakfitFont(Styles.messageFont)
                    .foregroundStyle(Styles.messageColor)
                
                if let actionTitle, let onAction {
                    
                    // Lien souligné, comme la maquette
                    Button(action: onAction) {
                        
                        Text(actionTitle)
                            .underline()
                        
                    }
                    .zakfitFont(Styles.messageFont)
                    .foregroundStyle(Styles.messageColor)
                    .padding(.top, Styles.actionTopPadding)
                    
                }
                
            }
            
            Spacer(minLength: 0)
            
            if let onClose {
                
                Button(action: onClose) {
                    
                    AppImage.Icon.close.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: closeSize, height: closeSize)
                        .foregroundStyle(Styles.titleColor)
                        // Zone tactile de 44 pt autour de la croix
                        .frame(width: Styles.touchTarget, height: Styles.touchTarget)
                        .contentShape(Rectangle())
                    
                }
                .buttonStyle(.plain)
                .padding(-Styles.closeInset)
                .accessibilityLabel("Masquer")
                
            }
            
        }
        .padding(Styles.padding)
        .background(Styles.fill, in: RoundedRectangle(cornerRadius: Styles.radius))
        // Avec un bouton, chaque élément reste lisible et touchable par VoiceOver
        .accessibilityElement(children: onAction == nil && onClose == nil ? .combine : .contain)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.l
    static let radius = AppToken.Radius.m
    static let icon = AppToken.Size.iconSmall
    static let titleFont = AppFont.Text.subhead
    static let titleColor = AppColor.Text.primary
    static let messageFont = AppFont.Text.footnote
    static let messageColor = AppColor.Text.secondary
    static let fill = AppColor.Status.neutralSoftFill
    static let actionTopPadding = AppToken.Spacing.xs3
    static let touchTarget = AppToken.Size.touchTarget
    // La zone tactile de la croix déborde dans la marge de l'encart
    static let closeInset = AppToken.Spacing.s
    
}

#Preview {
    
    VStack(spacing: AppToken.Spacing.l) {
        
        InfoCard(title: "Ton objectif de départ : 2030 kcal", message: "Calculé depuis ton profil (Mifflin-St Jeor). Modifiable dans Objectifs.")
        InfoCard(title: "Affine ton objectif", message: "Indique ton genre pour un calcul de tes calories plus précis.", actionTitle: "Compléter mon profil", onAction: { }, onClose: { })
        
    }
    .padding()
        .background(AppColor.Background.base)
    
}
