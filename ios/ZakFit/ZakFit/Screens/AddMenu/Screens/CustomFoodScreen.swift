// Aliment personnalisé (modale .sheet, depuis « Personnaliser » sur la fiche) : encart « pré-rempli », nom, valeurs pour 100 g, quantité, repas, « Ajouter au déjeuner ».

import SwiftUI

struct CustomFoodScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: CustomFoodViewModel
    @FocusState private var isQuantityFocused: Bool
    
    // Aliment créé et choisi : il rejoint le cadre d'Ajouter un aliment
    let onAdd: (SelectedFood) -> Void
    
    init(food: FoodResponse, mealType: MealType, dailyCalories: Int?, foodService: any FoodServicing, onAdd: @escaping (SelectedFood) -> Void) {
        
        _viewModel = State(initialValue: CustomFoodViewModel(food: food, mealType: mealType, dailyCalories: dailyCalories, service: foodService))
        self.onAdd = onAdd
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                    
                    VStack(alignment: .leading, spacing: Styles.spacing) {
                        
                        InfoCard(title: "Aliment pré-rempli", message: viewModel.prefilledMessage)
                        
                        FormField(label: "Nom", placeholder: "Mon aliment", text: $viewModel.name, isValid: !viewModel.trimmedName.isEmpty && viewModel.nameError == nil, error: viewModel.nameError)
                        
                    }
                    
                    section("Informations nutritionnelles (pour 100 g)") {
                        
                        Grid(horizontalSpacing: Styles.innerSpacing, verticalSpacing: Styles.spacing) {
                            
                            GridRow {
                                
                                FormField(label: "Protéines (g)", placeholder: "0", text: $viewModel.proteinText, keyboard: .decimalPad, isValid: !viewModel.proteinText.isEmpty)
                                FormField(label: "Glucides (g)", placeholder: "0", text: $viewModel.carbsText, keyboard: .decimalPad, isValid: !viewModel.carbsText.isEmpty)
                                
                            }
                            
                            GridRow {
                                
                                FormField(label: "Lipides (g)", placeholder: "0", text: $viewModel.fatText, keyboard: .decimalPad, isValid: !viewModel.fatText.isEmpty)
                                FormField(label: "Énergie (kcal)", placeholder: FoodMeasureResponse.format(viewModel.computedKcal), text: $viewModel.kcalText, keyboard: .decimalPad, isValid: true)
                                
                            }
                            
                        }
                        
                        Text("L'énergie se calcule toute seule à partir des macros ; tu peux la modifier.")
                            .zakfitFont(Styles.captionFont)
                            .foregroundStyle(Styles.secondaryColor)
                        
                        if let error = viewModel.valuesError {
                            
                            Text(error)
                                .zakfitFont(Styles.errorFont)
                                .foregroundStyle(Styles.errorColor)
                            
                        }
                        
                    }
                    
                    section("Quantité") { QuantityPicker(viewModel: viewModel.portion, isFocused: $isQuantityFocused) }
                    
                    section("Repas") {
                        
                        HStack(spacing: Styles.chipSpacing) {
                            
                            ForEach(MealType.allCases) { type in
                                
                                Chip(title: type.title, isSelected: viewModel.portion.mealType == type, tone: .food) { viewModel.portion.mealType = type }
                                
                            }
                            
                        }
                        
                    }
                    
                    if let error = viewModel.errorMessage {
                        
                        ErrorBanner(title: "Création impossible", message: error)
                        
                    }
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .scrollDismissesKeyboard(.interactively)
            .background { Styles.background.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                
                AppButton(title: viewModel.portion.addTitle, isLoading: viewModel.isLoading) {
                    
                    Task {
                        
                        guard let selected = await viewModel.add() else { return }
                        
                        onAdd(selected)
                        
                    }
                    
                }
                .disabled(!viewModel.canAdd)
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.buttonPadding)
                
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    
                    Text("Aliment personnalisé")
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.primaryColor)
                        .fixedSize()
                        .accessibilityAddTraits(.isHeader)
                    
                }
                .sharedBackgroundVisibility(.hidden)
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        
    }
    
    // Section : libellé en capitales Doto, puis le contenu
    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.innerSpacing) {
            
            Text(title)
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.tertiaryColor)
                .accessibilityAddTraits(.isHeader)
            
            content()
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl5
    static let spacing = AppToken.Spacing.l
    static let innerSpacing = AppToken.Spacing.s
    static let chipSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.xl3
    static let buttonPadding = AppToken.Spacing.l
    static let background = AppColor.Background.surface
    static let titleFont = AppFont.Title.title2
    static let labelFont = AppFont.Number.label
    static let captionFont = AppFont.Text.caption
    static let errorFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    static let errorColor = AppColor.Status.dangerText
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    CustomFoodScreen(food: PreviewFoodService.foods[1], mealType: .lunch, dailyCalories: 1920, foodService: PreviewFoodService()) { _ in }
    
}
