// Onboarding en 5 étapes obligatoires : « Étape n/5 », une description, la saisie, puis chevron retour et « Continuer » en bas.

import SwiftUI

struct OnboardingScreen: View {
    
    @Bindable var viewModel: SignUpViewModel
    
    @FocusState private var focusedField: SignUpViewModel.Field?
    
    var body: some View {
        
        VStack(spacing: Styles.spacing) {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.spacing) {
                    
                    Text("Étape \(viewModel.step)/\(SignUpViewModel.lastStep)")
                        .zakfitFont(Styles.stepFont)
                        .foregroundStyle(Styles.stepColor)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("Étape \(viewModel.step) sur \(SignUpViewModel.lastStep)")
                    
                    Text(description)
                        .zakfitFont(Styles.descriptionFont)
                        .foregroundStyle(Styles.descriptionColor)
                    
                    stepContent
                    
                    if let message = viewModel.errorMessage {
                        
                        Text(message)
                            .zakfitFont(Styles.errorFont)
                            .foregroundStyle(Styles.errorColor)
                        
                    }
                    
                }
                .padding(Styles.padding)
                
            }
            .scrollDismissesKeyboard(.interactively)
            
            // Chevron retour (bouton natif en verre) et bouton principal
            HStack(spacing: Styles.buttonSpacing) {
                
                Button {
                    
                    viewModel.back()
                    
                } label: {
                    
                    AppImage.Icon.chevronLeft.image
                        .frame(width: Styles.backButton, height: Styles.backButton)
                    
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .tint(Styles.backButtonColor)
                .accessibilityLabel("Étape précédente")
                
                AppButton(title: viewModel.primaryButtonTitle, isLoading: viewModel.isLoading) {
                    
                    Task { await viewModel.next() }
                    
                }
                .disabled(!viewModel.canContinue)
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.bottom, Styles.spacing)
            
        }
        .onChange(of: focusedField) { previous, _ in
            
            if let previous { viewModel.leave(previous) }
            
        }
        // Étape 5 : l'objectif de départ est recalculé par l'API à chaque choix d'objectif
        .task(id: estimateKey) {
            
            if viewModel.step == SignUpViewModel.lastStep { await viewModel.loadEstimate() }
            
        }
        
    }
    
}

extension OnboardingScreen {
    
    // MARK: - Contenu de chaque étape
    
    private var description: String {
        
        switch viewModel.step {
            
        case 1 : "Ces infos nous aident à calculer tes besoins au plus juste."
        case 2 : "On part d'où tu en es aujourd'hui, sans jugement."
        case 3 : "En dehors de ton travail, à quel point bouges-tu ?"
        case 4 : "Tu suis un régime particulier ? On en tiendra compte."
        default : "Qu'est-ce qui te motive ? Tu pourras changer d'avis quand tu veux."
            
        }
        
    }
    
    @ViewBuilder
    private var stepContent: some View {
        
        switch viewModel.step {
            
        case 1 :
            
            VStack(alignment: .leading, spacing: Styles.fieldSpacing) {
                
                Text("Date de naissance")
                    .zakfitFont(Styles.labelFont)
                    .foregroundStyle(Styles.labelColor)
                
                if viewModel.birthDate == nil {
                    
                    // Rien de choisi : le champ le dit, et « Continuer » reste désactivé
                    Button { viewModel.startBirthDate() } label: {
                        
                        HStack(spacing: Styles.buttonSpacing) {
                            
                            AppImage.Icon.calendar.image
                                .foregroundStyle(Styles.labelColor)
                            
                            Text("Choisis ta date de naissance")
                                .zakfitFont(Styles.descriptionFont)
                                .foregroundStyle(Styles.placeholderColor)
                            
                            Spacer()
                            
                        }
                        .padding(.horizontal, Styles.padding)
                        .frame(minHeight: Styles.fieldHeight)
                        .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
                        
                    }
                    .buttonStyle(.plain)
                    
                } else {
                    
                    // Sélecteur de date natif
                    DatePicker("Date de naissance", selection: birthDateBinding, in: BirthDate.range(), displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                        .tint(Styles.datePickerTint)
                    
                }
                
                if let message = viewModel.birthDateMessage {
                    
                    Text(message)
                        .zakfitFont(Styles.fieldErrorFont)
                        .foregroundStyle(Styles.errorColor)
                    
                }
                
            }
            
            numberField(.height, label: "Taille", icon: .ruler, placeholder: "Ta taille", text: $viewModel.heightText, unit: "cm", keyboard: .numberPad)
            
        case 2 :
            
            numberField(.weight, label: "Poids actuel", icon: .scale, placeholder: "Ton poids", text: $viewModel.weightText, unit: "kg", keyboard: .decimalPad)
            
            numberField(.targetWeight, label: "Poids que tu vises (si tu en as un)", icon: .target, placeholder: "Facultatif", text: $viewModel.targetWeightText, unit: "kg", keyboard: .decimalPad)
            
        case 3 :
            
            ForEach(ActivityLevel.allCases) { level in
                
                ChoiceRow(title: level.title, subtitle: level.subtitle, isSelected: viewModel.activityLevel == level) { viewModel.activityLevel = level }
                
            }
            
        case 4 :
            
            ForEach(DietaryRestriction.allCases) { restriction in
                
                ChoiceRow(title: restriction.title, isSelected: viewModel.dietaryRestriction == restriction) { viewModel.dietaryRestriction = restriction }
                
            }
            
        default :
            
            ForEach(HealthGoal.allCases) { goal in
                
                ChoiceRow(title: goal.title, isSelected: viewModel.healthGoal == goal) { viewModel.healthGoal = goal }
                
            }
            
            if viewModel.isEstimating {
                
                LoadingView(message: "Calcul de ton objectif…")
                    .frame(height: Styles.fieldHeight)
                
            } else if let calories = viewModel.estimatedCalories {
                
                InfoCard(title: "Ton objectif de départ : \(calories) kcal", message: "Calculé depuis ton profil (Mifflin-St Jeor). Modifiable dans Objectifs.")
                    .padding(.top, Styles.fieldSpacing)
                
            } else if let message = viewModel.estimateErrorMessage {
                
                InfoCard(title: "Objectif de départ", message: message)
                    .padding(.top, Styles.fieldSpacing)
                
            }
            
        }
        
    }
    
    private var estimateKey: String {
        
        "\(viewModel.step)-\(viewModel.healthGoal?.rawValue ?? "")"
        
    }
    
    // Date choisie (le sélecteur n'apparaît qu'une fois la date commencée)
    private var birthDateBinding: Binding<Date> {
        
        Binding(
            get: { viewModel.birthDate ?? BirthDate.defaultDate() },
            set: { viewModel.birthDate = $0 }
        )
        
    }
    
    private func numberField(_ field: SignUpViewModel.Field, label: String, icon: AppImage.Icon, placeholder: String, text: Binding<String>, unit: String, keyboard: UIKeyboardType) -> some View {
        
        FormField(label: label, icon: icon, placeholder: placeholder, text: text, keyboard: keyboard, unit: unit, isValid: viewModel.isValid(field), error: viewModel.error(for: field))
            .focused($focusedField, equals: field)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.l
    static let fieldSpacing = AppToken.Spacing.xs2
    static let buttonSpacing = AppToken.Spacing.s
    static let padding = AppToken.Spacing.xl3
    static let stepFont = AppFont.Number.label
    static let stepColor = AppColor.Text.tertiary
    static let descriptionFont = AppFont.Text.body
    static let descriptionColor = AppColor.Text.secondary
    static let labelFont = AppFont.Text.subhead
    static let labelColor = AppColor.Text.secondary
    static let placeholderColor = AppColor.Text.tertiary
    static let errorFont = AppFont.Text.callout
    static let fieldErrorFont = AppFont.Text.footnote
    static let errorColor = AppColor.Status.dangerText
    static let fieldHeight = AppToken.Size.field
    static let fieldFill = AppColor.Field.fill
    static let fieldRadius = AppToken.Radius.field
    static let datePickerTint = AppColor.Accent.graphic
    // Chevron retour : bouton natif en verre, icône en couleur de base
    static let backButton = AppToken.Size.touchTarget
    static let backButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    OnboardingScreen(viewModel: SignUpViewModel(sessionStore: SessionStore(keychain: KeychainService(service: "Preview"), service: PreviewAuthService()), goalService: PreviewGoalService()))
        .background(AppColor.Background.base)
    
}
