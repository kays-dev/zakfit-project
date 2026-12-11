// Profil (sheet plein écran, ouverte par l'avatar du Résumé) : identité, corps et activité, alimentation, « Enregistrer » et « Se déconnecter ».

import SwiftUI

struct ProfileScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionStore.self) private var sessionStore
    @State private var viewModel: ProfileViewModel
    @State private var isAccountPresented = false
    @State private var isLogOutAlertPresented = false
    @State private var isDeleteAlertPresented = false
    @State private var isDeleting = false
    @State private var deleteErrorMessage: String?
    @State private var isGoalsPresented = false
    
    private let goalService: any GoalServicing
    
    init(profileService: any ProfileServicing, goalService: any GoalServicing) {
        
        _viewModel = State(initialValue: ProfileViewModel(service: profileService, goalService: goalService))
        self.goalService = goalService
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            Group {
                
                switch viewModel.loadState {
                    
                case .loading :
                    LoadingView(message: "Chargement du profil…")
                
                case .failed(let message) :
                    ErrorStateView(message: message) {
                        
                        Task { await viewModel.load() }
                        
                    }
                
                case .loaded :
                    content
                    
                }
                
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background { Styles.background.ignoresSafeArea() }
            .screenTitle("Profil")
            .toolbar {
                
                // Bouton de fermeture natif (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .task { await viewModel.load() }
        // Objectifs : sheet plein écran
        .fullScreenCover(isPresented: $isGoalsPresented) {
            
            GoalsScreen(goalService: goalService) { goal in
                
                viewModel.goalSaved(goal)
                
            }
            
        }
        // Compte : sheet plein écran (prénom, nom, e-mail en lecture seule)
        .fullScreenCover(isPresented: $isAccountPresented) {
            
            if let profile = viewModel.profile {
                
                AccountScreen(profile: profile)
                
            }
            
        }
        
    }
    
    // Formulaire du profil, une fois chargé
    private var content: some View {
        
        ScrollView {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                // IDENTITÉ
                section("Identité") {
                    
                    PickerField(label: "Genre", selection: $viewModel.gender, options: Gender.allCases) { $0.title }
                    
                    birthDateField
                    
                    Button { isAccountPresented = true } label: {
                        
                        ProfileRow(icon: .user, title: "Compte", value: viewModel.fullName)
                        
                    }
                    .buttonStyle(.plain)
                    
                }
                
                // CORPS ET ACTIVITÉ
                section("Corps et activité") {
                    
                    PickerField(label: "Niveau d'activité", selection: $viewModel.activityLevel, options: (viewModel.activityLevel == nil ? [nil] : []) + ActivityLevel.allCases.map { Optional($0) }) { $0?.title ?? "À choisir" }
                    
                    PickerField(label: "Objectif de santé", selection: $viewModel.healthGoal, options: (viewModel.healthGoal == nil ? [nil] : []) + HealthGoal.allCases.map { Optional($0) }) { $0?.title ?? "À choisir" }
                    
                    Button { isGoalsPresented = true } label: {
                        
                        ProfileRow(icon: .target, title: "Objectifs", value: viewModel.goalText)
                        
                    }
                    .buttonStyle(.plain)
                    
                    // Lecture seule en V1 : la modification de la taille et du poids arrive avec les pesées (V2)
                    ProfileRow(icon: .ruler, title: "Mesures", value: viewModel.measuresText, showsChevron: false)
                    
                }
                
                // ALIMENTATION
                section("Alimentation") {
                    
                    PickerField(label: "Restriction alimentaire", selection: $viewModel.dietaryRestriction, options: DietaryRestriction.allCases) { $0.title }
                    
                    PickerField(label: "Orientation nutritionnelle", selection: $viewModel.nutritionPlan, options: [nil] + NutritionPlan.allCases.map { Optional($0) }) { $0?.title ?? "Aucune" }
                    
                }
                
                // Enregistrement : erreur ou confirmation juste avant le bouton
                VStack(spacing: Styles.buttonSpacing) {
                    
                    if let message = viewModel.failureMessage {
                        
                        ErrorBanner(title: "Enregistrement impossible", message: message)
                        
                    }
                    
                    if let message = viewModel.confirmationMessage {
                        
                        Text(message)
                            .zakfitFont(Styles.confirmationFont)
                            .foregroundStyle(Styles.confirmationColor)
                            .frame(maxWidth: .infinity)
                        
                    }
                    
                    AppButton(title: "Enregistrer", isLoading: viewModel.isSaving) {
                        
                        Task { await viewModel.save() }
                        
                    }
                    .disabled(!viewModel.canSave)
                    
                    // Déconnexion : confirmée par une alerte native, puis le jeton est effacé (aucune requête)
                    AppButton(title: "Se déconnecter", style: .secondary) {
                        
                        isLogOutAlertPresented = true
                        
                    }
                    
                    // Suppression du compte : confirmée par une alerte native (règle 2 du design system)
                    if let message = deleteErrorMessage {
                        
                        ErrorBanner(title: "Compte non supprimé", message: message)
                        
                    }
                    
                    AppButton(title: "Supprimer mon compte", style: .dangerText, isLoading: isDeleting) {
                        
                        isDeleteAlertPresented = true
                        
                    }
                    .disabled(isDeleting)
                    
                }
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.top, Styles.topPadding)
            .padding(.bottom, Styles.sectionSpacing)
            
        }
        .alert("Se déconnecter ?", isPresented: $isLogOutAlertPresented) {
            
            Button("Annuler", role: .cancel) { }
            
            Button("Se déconnecter", role: .destructive) { sessionStore.logout() }
            
        } message: {
            
            Text("Tu devras te reconnecter pour retrouver tes données.")
            
        }
        .alert("Supprimer ton compte ?", isPresented: $isDeleteAlertPresented) {
            
            Button("Supprimer", role: .destructive) {
                
                Task { await deleteAccount() }
                
            }
            
            Button("Annuler", role: .cancel) { }
            
        } message: {
            
            Text("Tes repas, activités, objectifs, pesées et aliments personnalisés seront supprimés. Cette action est définitive.")
            
        }
        .onChange(of: viewModel.confirmationMessage) { _, message in
            
            // VoiceOver annonce la confirmation
            if let message { AccessibilityNotification.Announcement(message).post() }
            
        }
        
    }
    
    //Supprimer le compte : en cas de succès, la session se ferme et l'app revient à la connexion
    private func deleteAccount() async {
        
        isDeleting = true
        deleteErrorMessage = nil
        
        defer { isDeleting = false }
        
        do {
            
            try await sessionStore.deleteAccount()
            
        } catch let error as APIError {
            
            deleteErrorMessage = error.message
            
        } catch {
            
            deleteErrorMessage = APIError.invalidResponse.message
            
        }
        
    }
    
    // Section du formulaire : 12 du titre au contenu, 16 entre les champs
    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.titleSpacing) {
            
            SectionTitle(title: title)
            
            VStack(alignment: .leading, spacing: Styles.fieldSpacing) {
                
                content()
                
            }
            
        }
        
    }
    
    // Date de naissance : sélecteur de date natif dans un champ, message sous le champ si l'âge sort des bornes
    private var birthDateField: some View {
        
        VStack(alignment: .leading, spacing: Styles.labelSpacing) {
            
            Text("Date de naissance")
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.labelColor)
            
            HStack {
                
                if viewModel.birthDate == nil {
                    
                    // Pas encore de date : on n'affiche pas une date par défaut qui ferait croire qu'elle est remplie
                    Button("Choisis ta date de naissance") {
                        
                        viewModel.birthDate = Calendar.current.date(byAdding: .year, value: -30, to: Date())
                        
                    }
                    .zakfitFont(Styles.valueFont)
                    .foregroundStyle(Styles.placeholderColor)
                    
                } else {
                    
                    DatePicker("Date de naissance", selection: Binding(get: { viewModel.birthDate ?? Date() }, set: { viewModel.birthDate = $0 }), in: ...Date(), displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                        .tint(Styles.datePickerTint)
                    
                }
                
                Spacer()
                
                AppImage.Icon.calendar.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.iconSize, height: Styles.iconSize)
                    .foregroundStyle(Styles.labelColor)
                    .accessibilityHidden(true)
                
            }
            .padding(.horizontal, Styles.fieldPadding)
            .frame(minHeight: Styles.fieldHeight)
            .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
            .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, lineWidth: AppToken.Border.thin))
            
            if let message = viewModel.birthDateMessage {
                
                Text(message)
                    .zakfitFont(Styles.errorFont)
                    .foregroundStyle(Styles.errorColor)
                    .onAppear { AccessibilityNotification.Announcement(message).post() }
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    // Échelle des écrans (ADR-0012) : 32 entre sections, 12 du titre de section au contenu, 16 entre champs
    static let sectionSpacing = AppToken.Spacing.xl5
    static let titleSpacing = AppToken.Spacing.s
    // 32 visibles sous la ligne du titre (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    static let fieldSpacing = AppToken.Spacing.l
    static let buttonSpacing = AppToken.Spacing.s
    static let labelSpacing = AppToken.Spacing.xs2
    static let padding = AppToken.Spacing.xl3
    static let background = AppColor.Background.base
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    static let labelFont = AppFont.Text.subhead
    static let labelColor = AppColor.Text.secondary
    static let valueFont = AppFont.Text.body
    static let placeholderColor = AppColor.Text.tertiary
    static let iconSize = AppToken.Size.iconSmall
    static let fieldPadding = AppToken.Spacing.l
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldFill = AppColor.Field.fill
    static let fieldBorder = AppColor.Border.field
    static let datePickerTint = AppColor.Accent.graphic
    static let errorFont = AppFont.Text.footnote
    static let errorColor = AppColor.Status.dangerText
    static let confirmationFont = AppFont.Text.footnote
    static let confirmationColor = AppColor.Status.successText
    
}

#Preview {
    
    let session = SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService())
    
    ProfileScreen(profileService: PreviewProfileService(), goalService: PreviewGoalService())
        .environment(session)
    
}
