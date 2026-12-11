// « Crée ton compte » (page à part entière, sans bouton retour), puis l'onboarding en 5 étapes dans la même sheet.

import SwiftUI

struct SignUpScreen: View {
    
    @State private var viewModel: SignUpViewModel
    
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: SignUpViewModel.Field?
    
    init(sessionStore: SessionStore, goalService: any GoalServicing) {
        
        _viewModel = State(initialValue: SignUpViewModel(sessionStore: sessionStore, goalService: goalService))
        
    }
    
    var body: some View {
        
        Group {
            
            if viewModel.step == 0 {
                
                accountForm
                
            } else {
                
                OnboardingScreen(viewModel: viewModel)
                
            }
            
        }
        // Le fond couvre aussi la zone du clavier
        .background { Styles.background.ignoresSafeArea() }
        .animation(.easeInOut(duration: Styles.animationDuration), value: viewModel.step)
        
    }
    
}

extension SignUpScreen {
    
    // MARK: - Formulaire « Crée ton compte »
    private var accountForm: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.spacing) {
                
                ScreenTitle(title: "Crée ton compte")
                
                field(.firstName, label: "Prénom", icon: .user, placeholder: "Ton prénom", text: $viewModel.firstName, contentType: .givenName)
                
                field(.lastName, label: "Nom", icon: .user, placeholder: "Ton nom", text: $viewModel.lastName, contentType: .familyName)
                
                field(.email, label: "E-mail", icon: .mail, placeholder: "nom@exemple.fr", text: $viewModel.email, keyboard: .emailAddress, contentType: .emailAddress)
                
                field(.password, label: "Mot de passe", icon: .lock, placeholder: "8 caractères au minimum", text: $viewModel.password, isSecure: true, contentType: .newPassword)
                
                field(.confirmation, label: "Confirmation du mot de passe", icon: .lock, placeholder: "Retape ton mot de passe", text: $viewModel.confirmation, isSecure: true, contentType: .newPassword)
                
                if let message = viewModel.errorMessage {
                    
                    Text(message)
                        .zakfitFont(Styles.errorFont)
                        .foregroundStyle(Styles.errorColor)
                    
                }
                
                AppButton(title: viewModel.primaryButtonTitle) {
                    
                    Task { await viewModel.next() }
                    
                }
                .disabled(!viewModel.canContinue)
                
                // Plus d'espace avant le bouton qu'entre les champs (maquettes : 32)
                
                .padding(.top, Styles.buttonTopPadding)
                
                HStack(spacing: Styles.linkSpacing) {
                    
                    Text("Déjà un compte ?")
                        .foregroundStyle(Styles.linkTextColor)
                    
                    Button("Se connecter") { dismiss() }
                        .foregroundStyle(Styles.linkColor)
                    
                }
                .zakfitFont(Styles.linkFont)
                .frame(maxWidth: .infinity)
                
                // Logo en bas de la page (maquettes du 10/12)
                AppImage.launchLogo
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.logoWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Styles.logoTopPadding)
                    .accessibilityHidden(true)
                
            }
            // Titre sur la ligne des boutons des autres écrans : pas de marge en haut (maquettes)
            .padding([.horizontal, .bottom], Styles.padding)
            
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focusedField) { previous, _ in
            
            // Un champ quitté affiche son message s'il est faux
            if let previous { viewModel.leave(previous) }
            
        }
        
    }
    
    private func field(_ field: SignUpViewModel.Field, label: String, icon: AppImage.Icon, placeholder: String, text: Binding<String>, isSecure: Bool = false, keyboard: UIKeyboardType = .default, contentType: UITextContentType? = nil) -> some View {
        
        FormField(label: label, icon: icon, placeholder: placeholder, text: text, isSecure: isSecure, keyboard: keyboard, contentType: contentType, isValid: viewModel.isValid(field), error: viewModel.error(for: field))
            .focused($focusedField, equals: field)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.l
    static let buttonTopPadding = AppToken.Spacing.l
    static let padding = AppToken.Spacing.xl3
    static let linkSpacing = AppToken.Spacing.xs3
    static let logoTopPadding = AppToken.Spacing.xl5
    static let background = AppColor.Background.base
    static let animationDuration = AppToken.Animation.base
    static let errorFont = AppFont.Text.callout
    static let errorColor = AppColor.Status.dangerText
    static let linkFont = AppFont.Text.footnote
    static let linkTextColor = AppColor.Text.secondary
    static let linkColor = AppColor.Text.primary
    static let logoWidth = AppToken.Size.logoSmall
    
}

#Preview {
    
    SignUpScreen(sessionStore: SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()), goalService: PreviewGoalService())
    
}
