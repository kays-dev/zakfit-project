// Compte (sheet plein écran, ouverte depuis le Profil) : prénom, nom et e-mail en lecture seule, puis « Modifier le mot de passe ».

import SwiftUI

struct AccountScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PasswordViewModel
    @FocusState private var focusedField: PasswordViewModel.Field?
    
    let profile: UserResponse
    
    init(profile: UserResponse, profileService: any ProfileServicing) {
        
        self.profile = profile
        _viewModel = State(initialValue: PasswordViewModel(service: profileService))
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                    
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
                    
                    // MODIFIER LE MOT DE PASSE
                    passwordSection
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.top, Styles.topPadding)
                
            }
            .scrollDismissesKeyboard(.interactively)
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

extension AccountScreen {
    
    // MODIFIER LE MOT DE PASSE : actuel, nouveau, confirmation, puis le bouton
    private var passwordSection: some View {
        
        VStack(alignment: .leading, spacing: Styles.titleSpacing) {
            
            SectionTitle(title: "Modifier le mot de passe")
            
            VStack(alignment: .leading, spacing: Styles.fieldSpacing) {
                
                FormField(label: "Mot de passe actuel", icon: .lock, placeholder: "Ton mot de passe actuel", text: $viewModel.currentPassword, isSecure: true, contentType: .password, isValid: viewModel.isValid(.current), error: viewModel.error(for: .current))
                    .focused($focusedField, equals: .current)
                
                FormField(label: "Nouveau mot de passe", icon: .lock, placeholder: "8 caractères au minimum", text: $viewModel.newPassword, isSecure: true, contentType: .newPassword, isValid: viewModel.isValid(.new), error: viewModel.error(for: .new))
                    .focused($focusedField, equals: .new)
                
                FormField(label: "Confirmation", icon: .lock, placeholder: "Retape le nouveau mot de passe", text: $viewModel.confirmation, isSecure: true, contentType: .newPassword, isValid: viewModel.isValid(.confirmation), error: viewModel.error(for: .confirmation))
                    .focused($focusedField, equals: .confirmation)
                
                Text("8 caractères minimum. Ta session reste ouverte après le changement.")
                    .zakfitFont(Styles.noteFont)
                    .foregroundStyle(Styles.noteColor)
                
                // Erreur ou confirmation juste avant le bouton
                if let message = viewModel.failureMessage {
                    
                    ErrorBanner(title: "Mot de passe inchangé", message: message)
                    
                }
                
                if let message = viewModel.confirmationMessage {
                    
                    Text(message)
                        .zakfitFont(Styles.noteFont)
                        .foregroundStyle(Styles.confirmationColor)
                        .frame(maxWidth: .infinity)
                    
                }
                
                AppButton(title: "Changer le mot de passe", isLoading: viewModel.isLoading) {
                    
                    focusedField = nil
                    Task { await viewModel.submit() }
                    
                }
                .disabled(!viewModel.canSubmit)
                
            }
            
        }
        .onChange(of: focusedField) { previous, _ in
            
            // Un champ quitté affiche son message s'il est faux
            if let previous { viewModel.leave(previous) }
            
        }
        .onChange(of: viewModel.confirmationMessage) { _, message in
            
            // VoiceOver annonce la confirmation
            if let message { AccessibilityNotification.Announcement(message).post() }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl5
    static let titleSpacing = AppToken.Spacing.s
    static let noteFont = AppFont.Text.footnote
    static let noteColor = AppColor.Text.secondary
    static let confirmationColor = AppColor.Status.successText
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
    
    AccountScreen(profile: PreviewProfileService.kayla, profileService: PreviewProfileService())
    
}
