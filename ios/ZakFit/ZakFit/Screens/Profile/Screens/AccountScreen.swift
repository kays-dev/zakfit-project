// Compte (sheet plein écran, ouverte depuis le Profil) : prénom, nom et e-mail en lecture seule ; le mot de passe arrive avec F08.

import SwiftUI

struct AccountScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    
    let profile: UserResponse
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: Styles.titleSpacing) {
                    
                    SectionTitle(title: "Identifiants")
                    
                    VStack(alignment: .leading, spacing: Styles.fieldSpacing) {
                        
                        HStack(alignment: .top, spacing: Styles.fieldSpacing) {
                            
                            FormField(label: "Prénom", icon: .user, placeholder: "", text: .constant(profile.firstName))
                            
                            FormField(label: "Nom", icon: .user, placeholder: "", text: .constant(profile.lastName))
                            
                        }
                        
                        FormField(label: "E-mail", icon: .mail, placeholder: "", text: .constant(profile.email), keyboard: .emailAddress)
                        
                    }
                    // Lecture seule en V1 (maquettes du 10/12)
                    .disabled(true)
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.top, Styles.topPadding)
                
            }
            .background { Styles.background.ignoresSafeArea() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                // Retour natif (verre d'iOS 26) : revient au Profil
                ToolbarItem(placement: .topBarLeading) {
                    
                    Button { dismiss() } label: {
                        
                        AppImage.Icon.chevronLeft.image
                        
                    }
                    .accessibilityLabel("Retour au profil")
                    .tint(Styles.toolbarButtonColor)
                    
                }
                
                // Nom de la vue en Doto, à la place du titre
                ToolbarItem(placement: .principal) {
                    
                    Text("Compte")
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.titleColor)
                        .accessibilityAddTraits(.isHeader)
                    
                }
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let titleSpacing = AppToken.Spacing.s
    static let fieldSpacing = AppToken.Spacing.l
    static let padding = AppToken.Spacing.xl3
    // 32 visibles entre la ligne du titre et le contenu (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    static let background = AppColor.Background.base
    static let titleFont = AppFont.Number.label
    static let titleColor = AppColor.Text.secondary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    AccountScreen(profile: PreviewProfileService.kayla)
    
}
