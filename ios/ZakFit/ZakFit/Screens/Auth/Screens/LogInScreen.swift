// Écran de connexion « Bon retour » : affiché sans session valide ; lien vers l'inscription.

import SwiftUI

struct LogInScreen: View {
    
    @Environment(SessionStore.self) private var sessionStore
    @State private var viewModel: LogInViewModel
    
    private let goalService: any GoalServicing
    @State private var isSignUpPresented = false
    @FocusState private var focusedField: LogInViewModel.Field?
    
    init(sessionStore: SessionStore, goalService: any GoalServicing) {
        
        _viewModel = State(initialValue: LogInViewModel(sessionStore: sessionStore))
        self.goalService = goalService
        
    }
    
    var body: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.spacing) {
                
                ScreenTitle(title: "Bon retour")
                
                // Session expirée ou illisible (401 sur un appel protégé)
                if let message = viewModel.sessionMessage, viewModel.failure == nil {
                    
                    ErrorBanner(title: viewModel.sessionTitle, message: message)
                    
                }
                
                FormField(label: "E-mail", icon: .mail, placeholder: "nom@exemple.fr", text: $viewModel.email, keyboard: .emailAddress, contentType: .username, isValid: viewModel.isValid(.email), error: viewModel.error(for: .email))
                    .focused($focusedField, equals: .email)
                
                FormField(label: "Mot de passe", icon: .lock, placeholder: "Ton mot de passe", text: $viewModel.password, isSecure: true, contentType: .password, isValid: viewModel.isValid(.password), error: viewModel.error(for: .password))
                    .focused($focusedField, equals: .password)
                
                // Erreur de connexion, juste avant le bouton
                if let failure = viewModel.failure {
                    
                    ErrorBanner(title: failure.title, message: failure.message)
                    
                }
                
                AppButton(title: "Se connecter", isLoading: viewModel.isLoading) {
                    
                    Task { await viewModel.submit() }
                    
                }
                .disabled(!viewModel.canSubmit)
                
                // Plus d'espace avant le bouton qu'entre les champs (maquettes : 32)
                
                .padding(.top, Styles.buttonTopPadding)
                
                HStack(spacing: Styles.linkSpacing) {
                    
                    Text("Pas encore de compte ?")
                        .foregroundStyle(Styles.linkTextColor)
                    
                    Button("Créer un compte") { isSignUpPresented = true }
                        .foregroundStyle(Styles.linkColor)
                    
                }
                .zakfitFont(Styles.linkFont)
                .frame(maxWidth: .infinity)
                
            }
            // Titre sur la ligne des boutons des autres écrans : pas de marge en haut (maquettes)
            .padding([.horizontal, .bottom], Styles.padding)
            
        }
        .scrollDismissesKeyboard(.interactively)
        // Logo en bas de la page (maquettes du 10/12) ; masqué pendant la saisie pour ne pas remonter avec le clavier
        .safeAreaInset(edge: .bottom) {
            
            if focusedField == nil {
                
                AppImage.launchLogo
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.logoWidth)
                    .padding(.bottom, Styles.padding)
                    .accessibilityHidden(true)
                
            }
            
        }
        .animation(.easeInOut(duration: Styles.logoAnimationDuration), value: focusedField)
        .background { Styles.background.ignoresSafeArea() }
        .onChange(of: focusedField) { previous, _ in
            
            if let previous { viewModel.leave(previous) }
            
        }
        // Inscription : page à part entière, sans bouton retour
        .fullScreenCover(isPresented: $isSignUpPresented) {
            
            SignUpScreen(sessionStore: sessionStore, goalService: goalService)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.l
    static let buttonTopPadding = AppToken.Spacing.l
    static let padding = AppToken.Spacing.xl3
    static let linkSpacing = AppToken.Spacing.xs3
    static let linkFont = AppFont.Text.footnote
    static let linkTextColor = AppColor.Text.secondary
    static let linkColor = AppColor.Text.primary
    static let logoWidth = AppToken.Size.logoSmall
    static let logoAnimationDuration = AppToken.Animation.fast
    static let background = AppColor.Background.base
    
}

#Preview {
    
    let session = SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService())
    
    LogInScreen(sessionStore: session, goalService: PreviewGoalService())
        .environment(session)
    
}
