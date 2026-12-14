// Objectifs (sheet plein écran, ouverte depuis le Profil) : calories par jour (automatique ou manuel), macros, activité de la semaine, poids visé.
// Automatique avec un profil incomplet : encadré « Mode automatique indisponible » et « Compléter mon profil » (retour au Profil).

import SwiftUI

struct GoalsScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: GoalsViewModel
    @FocusState private var focusedField: GoalsViewModel.Field?
    
    // Prévient le Profil qu'un objectif a été enregistré (ligne « Objectifs »)
    private let onSaved: (GoalResponse) -> Void
    
    init(goalService: any GoalServicing, onSaved: @escaping (GoalResponse) -> Void = { _ in }) {
        
        _viewModel = State(initialValue: GoalsViewModel(service: goalService))
        self.onSaved = onSaved
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            Group {
                
                switch viewModel.loadState {
                    
                case .loading :
                    LoadingView(message: "Chargement des objectifs…")
                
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
                    
                    Text("Objectifs")
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.titleColor)
                        .accessibilityAddTraits(.isHeader)
                    
                }
                
            }
            
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.confirmationMessage) { _, message in
            
            guard let message else { return }
            
            // VoiceOver annonce la confirmation ; le Profil met à jour sa ligne « Objectifs »
            AccessibilityNotification.Announcement(message).post()
            if let goal = viewModel.goal { onSaved(goal) }
            
        }
        
    }
    
    // Formulaire, une fois l'objectif chargé
    private var content: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                // État vide : pas encore d'objectif
                if viewModel.isEmpty {
                    
                    Text("Tu n'as pas encore d'objectif. Choisis-en un ci-dessous : il s'appliquera dès aujourd'hui.")
                        .zakfitFont(Styles.noteFont)
                        .foregroundStyle(Styles.noteColor)
                    
                }
                
                // CALORIES PAR JOUR
                section("Calories par jour") {
                    
                    // Choix Automatique / Manuel : les puces des maquettes
                    HStack(spacing: Styles.chipSpacing) {
                        
                        ForEach(CalorieMode.allCases) { mode in
                            
                            Chip(title: mode.title, isSelected: viewModel.calorieMode == mode) {
                                
                                Task { await viewModel.select(mode) }
                                
                            }
                            
                        }
                        
                    }
                    
                    if viewModel.isProfileIncomplete {
                        
                        // Profil incomplet (maquette GoalsScreen / incomplete-profile) : encadré, retour au Profil, passage en manuel
                        Banner(title: "Mode automatique indisponible", message: viewModel.missingMessage, tone: .warning)
                        
                        AppButton(title: "Compléter mon profil", style: .secondary) { dismiss() }
                        
                        Text("En attendant, passe en mode manuel pour saisir ton objectif.")
                            .zakfitFont(Styles.noteFont)
                            .foregroundStyle(Styles.noteColor)
                        
                    } else {
                        
                        field(.calories, label: "Objectif calorique", icon: .flame, text: $viewModel.caloriesText, unit: "kcal")
                            .disabled(!viewModel.isCaloriesEditable)
                        
                        if !viewModel.isCaloriesEditable {
                            
                            Text("Calculé depuis ton profil (âge, taille, poids, activité) et ton objectif de santé, à chaque enregistrement.")
                                .zakfitFont(Styles.noteFont)
                                .foregroundStyle(Styles.noteColor)
                            
                        }
                        
                        if let boundMessage = viewModel.boundMessage {
                            
                            Text(boundMessage)
                                .zakfitFont(Styles.noteFont)
                                .foregroundStyle(Styles.noteColor)
                            
                        }
                        
                    }
                    
                }
                
                // MACROS PAR JOUR
                section("Macros par jour") {
                    
                    field(.protein, label: "Protéines", icon: .drumstick, text: $viewModel.proteinText, unit: "g")
                    
                    field(.carbs, label: "Glucides", icon: .wheat, text: $viewModel.carbsText, unit: "g")
                    
                    field(.fat, label: "Lipides", icon: .droplet, text: $viewModel.fatText, unit: "g")
                    
                }
                
                // ACTIVITÉ PAR SEMAINE
                section("Activité par semaine") {
                    
                    HStack(alignment: .top, spacing: Styles.fieldSpacing) {
                        
                        field(.sessions, label: "Séances", icon: .dumbbell, text: $viewModel.sessionsText)
                        
                        field(.minutes, label: "Minutes", icon: .timer, text: $viewModel.minutesText)
                        
                    }
                    
                    field(.burned, label: "Calories brûlées", icon: .flame, text: $viewModel.burnedText, unit: "kcal")
                    
                }
                
                // POIDS
                section("Poids") {
                    
                    field(.targetWeight, label: "Poids visé", icon: .target, text: $viewModel.targetWeightText, unit: "kg", keyboard: .decimalPad)
                    
                }
                
                // Enregistrement : erreur ou confirmation juste avant le bouton
                VStack(spacing: Styles.buttonSpacing) {
                    
                    if let message = viewModel.failureMessage {
                        
                        Banner(title: "Enregistrement impossible", message: message)
                        
                    }
                    
                    if let message = viewModel.confirmationMessage {
                        
                        Text(message)
                            .zakfitFont(Styles.noteFont)
                            .foregroundStyle(Styles.confirmationColor)
                            .frame(maxWidth: .infinity)
                        
                    }
                    
                    AppButton(title: "Enregistrer", isLoading: viewModel.isSaving) {
                        
                        focusedField = nil
                        Task { await viewModel.save() }
                        
                    }
                    .disabled(viewModel.isSaving)
                    
                }
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.top, Styles.topPadding)
            .padding(.bottom, Styles.sectionSpacing)
            
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focusedField) { previous, _ in
            
            // Un champ quitté affiche son message s'il est faux
            if let previous { viewModel.leave(previous) }
            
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
    
    private func field(_ field: GoalsViewModel.Field, label: String, icon: AppImage.Icon, text: Binding<String>, unit: String? = nil, keyboard: UIKeyboardType = .numberPad) -> some View {
        
        FormField(label: label, icon: icon, placeholder: "—", text: text, keyboard: keyboard, unit: unit, error: viewModel.error(for: field))
            .focused($focusedField, equals: field)
        
    }
    
}

fileprivate struct Styles {
    
    // Échelle des écrans (ADR-0012) : 32 entre sections, 12 du titre de section au contenu, 16 entre champs
    static let sectionSpacing = AppToken.Spacing.xl5
    static let titleSpacing = AppToken.Spacing.s
    static let fieldSpacing = AppToken.Spacing.l
    static let buttonSpacing = AppToken.Spacing.s
    static let chipSpacing = AppToken.Spacing.xs2
    static let padding = AppToken.Spacing.xl3
    // 32 visibles sous la ligne du titre (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    static let background = AppColor.Background.base
    static let titleFont = AppFont.Number.label
    static let titleColor = AppColor.Text.secondary
    static let noteFont = AppFont.Text.footnote
    static let noteColor = AppColor.Text.secondary
    static let confirmationColor = AppColor.Status.successText
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    GoalsScreen(goalService: PreviewGoalService())
    
}
