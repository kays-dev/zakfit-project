// Créer un aliment (modale .sheet) en 2 étapes, comme l'onboarding : 1. nom, famille, méthode ; 2. ingrédients ou étiquette, valeurs pour 100 g calculées.

import SwiftUI

struct CreateFoodScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: CreateFoodViewModel
    
    private let foodService: any FoodServicing
    private let mealService: any MealServicing
    private let goalService: any GoalServicing
    // Aliment créé : la fiche s'ouvre ensuite pour choisir la quantité
    let onCreated: (FoodResponse) -> Void
    
    @ScaledMetric(relativeTo: .body) private var emojiSize = AppToken.Size.emojiTile
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconMini
    
    init(foodService: any FoodServicing, mealService: any MealServicing, goalService: any GoalServicing, dailyCalories: Int?, onCreated: @escaping (FoodResponse) -> Void) {
        
        _viewModel = State(initialValue: CreateFoodViewModel(service: foodService, dailyCalories: dailyCalories))
        self.foodService = foodService
        self.mealService = mealService
        self.goalService = goalService
        self.onCreated = onCreated
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.spacing) {
                    
                    VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                        
                        Text("Étape \(viewModel.step)/\(CreateFoodViewModel.lastStep)")
                            .zakfitFont(Styles.stepFont)
                            .foregroundStyle(Styles.tertiaryColor)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Étape \(viewModel.step) sur \(CreateFoodViewModel.lastStep)")
                        
                        Text(viewModel.title)
                            .zakfitFont(Styles.titleFont)
                            .foregroundStyle(Styles.primaryColor)
                            .accessibilityAddTraits(.isHeader)
                        
                    }
                    
                    if viewModel.step == 1 {
                        
                        foodStep
                        
                    } else if viewModel.method == .ingredients {
                        
                        ingredientsStep
                        
                    } else {
                        
                        labelStep
                        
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
            .safeAreaInset(edge: .bottom) { bottomBar }
            .toolbar {
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .task { await viewModel.loadTypes() }
        // « + Ajouter un ingrédient » : la même recherche qu'Ajouter un aliment, l'aliment choisi revient ici
        .sheet(isPresented: $viewModel.isIngredientSearchPresented) {
            
            AddFoodScreen(foodService: foodService, mealService: mealService, goalService: goalService, onPickIngredient: { viewModel.add($0) })
                .presentationDragIndicator(.visible)
            
        }
        
    }
    
    // Étape 1 : nom, famille, méthode
    private var foodStep: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            FormField(label: "Nom", placeholder: "Muesli maison", text: $viewModel.name, isValid: !viewModel.trimmedName.isEmpty && viewModel.nameError == nil, error: viewModel.nameError)
            
            // Famille : menu natif, vide tant que rien n'est choisi
            PickerField(label: "Famille", selection: Binding(get: { viewModel.foodType ?? "" }, set: { viewModel.foodType = $0.isEmpty ? nil : $0 }), options: [""] + viewModel.foodTypes) { type in
                
                type.isEmpty ? "Choisir une famille" : FoodTypeName.title(for: type)
                
            }
            
            // Familles impossibles à charger : le dire, et proposer de réessayer
            if let error = viewModel.typesError {
                
                HStack(alignment: .firstTextBaseline) {
                    
                    Text(error)
                        .zakfitFont(Styles.errorFont)
                        .foregroundStyle(Styles.errorColor)
                    
                    Spacer()
                    
                    Button("Réessayer") { Task { await viewModel.loadTypes() } }
                        .zakfitFont(Styles.labelFont)
                    
                }
                
            }
            
            VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                
                Text("Comment le remplir ?")
                    .zakfitFont(Styles.labelFont)
                    .foregroundStyle(Styles.secondaryColor)
                
                ForEach(CreateFoodViewModel.Method.allCases) { method in
                    
                    ChoiceRow(title: method.title, subtitle: method.subtitle, isSelected: viewModel.method == method) { viewModel.method = method }
                    
                }
                
            }
            
        }
        
    }
    
    // Étape 2 : ingrédients avec leur quantité, poids total et portions, valeurs pour 100 g
    private var ingredientsStep: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            ForEach(viewModel.ingredients) { ingredient in
                
                HStack(spacing: Styles.innerSpacing) {
                    
                    Text(ingredient.food.emoji)
                        .zakfitFont(Styles.emojiFont)
                        .frame(width: emojiSize, height: emojiSize)
                        .background(Styles.raisedFill, in: RoundedRectangle(cornerRadius: Styles.emojiRadius))
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: Styles.textSpacing) {
                        
                        Text(ingredient.food.name)
                            .zakfitFont(Styles.valueFont)
                            .foregroundStyle(Styles.primaryColor)
                        
                        Text(ingredient.detailText)
                            .zakfitFont(Styles.captionFont)
                            .foregroundStyle(Styles.secondaryColor)
                        
                    }
                    
                    Spacer()
                    
                    Button { viewModel.remove(ingredient) } label: {
                        
                        AppImage.Icon.close.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: iconSize, height: iconSize)
                            .foregroundStyle(Styles.primaryColor)
                            .frame(width: emojiSize, height: emojiSize)
                            .background(Styles.raisedFill, in: Circle())
                        
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Retirer \(ingredient.food.name)")
                    
                }
                
            }
            
            dashedButton("+ Ajouter un ingrédient") { viewModel.isIngredientSearchPresented = true }
            
            HStack(alignment: .top, spacing: Styles.innerSpacing) {
                
                FormField(label: "Poids total (g)", placeholder: viewModel.ingredientsGrams > 0 ? FoodMeasureResponse.format(viewModel.ingredientsGrams) : "0", text: $viewModel.totalWeightText, keyboard: .decimalPad, isValid: (viewModel.totalWeight ?? 0) > 0)
                
                FormField(label: "Portions", placeholder: "1", text: $viewModel.portionsText, keyboard: .numberPad, isValid: viewModel.portions != nil)
                
            }
            
            nutritionSection
            
        }
        
    }
    
    // Étape 2 : valeurs recopiées de l'étiquette pour le poids écrit, énergie calculée et modifiable, portion
    private var labelStep: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            FormField(label: "Valeurs pour (g)", placeholder: "100", text: $viewModel.labelGramsText, keyboard: .decimalPad, isValid: !viewModel.labelGramsText.isEmpty)
            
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
            
            Text("L'énergie se calcule toute seule (protéines × 4, glucides × 4, lipides × 9). Modifie-la si le paquet indique une autre valeur.")
                .zakfitFont(Styles.captionFont)
                .foregroundStyle(Styles.secondaryColor)
            
            FormField(label: "Une portion (g)", placeholder: "Facultatif", text: $viewModel.portionText, keyboard: .decimalPad, isValid: viewModel.portionGrams != nil)
            
            nutritionSection
            
        }
        
    }
    
    // Valeurs pour 100 g calculées, et le message si elles sont impossibles
    @ViewBuilder
    private var nutritionSection: some View {
        
        if let per100g = viewModel.per100g {
            
            VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                
                Text("Informations nutritionnelles (pour 100 g)")
                    .zakfitFont(Styles.stepFont)
                    .foregroundStyle(Styles.tertiaryColor)
                    .accessibilityAddTraits(.isHeader)
                
                NutritionFacts(nutrients: per100g, ringProgress: viewModel.ringProgress, kcalText: "\(Int(per100g.kcal.rounded()))")
                
                if let error = viewModel.valuesError {
                    
                    Text(error)
                        .zakfitFont(Styles.errorFont)
                        .foregroundStyle(Styles.errorColor)
                    
                }
                
            }
            
        }
        
    }
    
    // Chevron retour (ferme sur l'étape 1) et bouton principal
    private var bottomBar: some View {
        
        HStack(spacing: Styles.innerSpacing) {
            
            Button {
                
                if viewModel.step == 1 { dismiss() } else { viewModel.back() }
                
            } label: {
                
                AppImage.Icon.chevronLeft.image
                    .frame(width: Styles.touchTarget, height: Styles.touchTarget)
                
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .tint(Styles.toolbarButtonColor)
            .accessibilityLabel(viewModel.step == 1 ? "Fermer" : "Étape précédente")
            
            AppButton(title: viewModel.primaryButtonTitle, isLoading: viewModel.isLoading) {
                
                Task {
                    
                    guard let food = await viewModel.next() else { return }
                    
                    onCreated(food)
                    
                }
                
            }
            .disabled(!viewModel.canContinue)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.bottom, Styles.innerSpacing)
        
    }
    
    // Bouton en cadre pointillé (« + Ajouter un ingrédient »)
    private func dashedButton(_ title: String, action: @escaping () -> Void) -> some View {
        
        Button(action: action) {
            
            Text(title)
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.secondaryColor)
                .frame(maxWidth: .infinity, minHeight: Styles.fieldHeight)
                .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, style: StrokeStyle(lineWidth: AppToken.Border.thin, dash: [Styles.dash, Styles.dashGap])))
                .contentShape(Rectangle())
            
        }
        .buttonStyle(.plain)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.l
    static let innerSpacing = AppToken.Spacing.s
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.xl3
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldBorder = AppColor.Border.field
    static let dash = AppToken.Scale.primitive4 + AppToken.Scale.primitive2
    static let dashGap = AppToken.Scale.primitive4
    static let touchTarget = AppToken.Size.touchTarget
    static let emojiRadius = AppToken.Radius.m
    static let raisedFill = AppColor.Field.fill
    static let background = AppColor.Background.surface
    static let stepFont = AppFont.Number.label
    static let titleFont = AppFont.Title.title1
    static let labelFont = AppFont.Text.subhead
    static let valueFont = AppFont.Text.body
    static let captionFont = AppFont.Text.caption
    static let emojiFont = AppFont.Text.headline
    static let errorFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    static let errorColor = AppColor.Status.dangerText
    // Boutons de la barre du haut et chevron : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    CreateFoodScreen(foodService: PreviewFoodService(), mealService: PreviewMealService(), goalService: PreviewGoalService(), dailyCalories: 1920) { _ in }
    
}
