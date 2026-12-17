// Fiche d'un aliment (2ᵉ modale .sheet, par-dessus Ajouter un aliment) : informations nutritionnelles, quantité, repas, « Ajouter au déjeuner ».
// En mode ingrédient (Créer un aliment) : sans repas, « Ajouter l'ingrédient ».
// En modification (ligne d'un repas, écrans Repas et Résumé) : repas modifiable (F35), « Retirer » et « Enregistrer ».
// « Personnaliser » (aliment Ciqual) ouvre Aliment personnalisé, pré-rempli avec cet aliment.

import SwiftUI

struct FoodDetailScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: FoodDetailViewModel
    @FocusState private var isQuantityFocused: Bool
    
    // Ingrédient d'un aliment à créer : pas de choix du repas
    let isIngredient: Bool
    // « Personnaliser » : absent en mode ingrédient et pour mes propres aliments
    let onCustomize: (() -> Void)?
    let onAdd: (SelectedFood) -> Void
    // Modification d'une ligne de repas : « Retirer » ; nil à l'ajout
    var onRemove: (() -> Void)? = nil
    
    @ScaledMetric(relativeTo: .largeTitle) private var emojiSize = AppToken.Scale.primitive56
    
    init(food: FoodResponse, mealType: MealType, dailyCalories: Int?, isIngredient: Bool = false, onCustomize: (() -> Void)? = nil, onAdd: @escaping (SelectedFood) -> Void) {
        
        _viewModel = State(initialValue: FoodDetailViewModel(food: food, mealType: mealType, dailyCalories: dailyCalories))
        self.isIngredient = isIngredient
        self.onCustomize = onCustomize
        self.onAdd = onAdd
        
    }
    
    // Modifier une ligne d'un repas : unité et quantité de la ligne
    init(food: FoodResponse, item: MealItemResponse, mealType: MealType, dailyCalories: Int?, onRemove: @escaping () -> Void, onSave: @escaping (SelectedFood) -> Void) {
        
        _viewModel = State(initialValue: FoodDetailViewModel(food: food, item: item, mealType: mealType, dailyCalories: dailyCalories))
        isIngredient = false
        onCustomize = nil
        onAdd = onSave
        self.onRemove = onRemove
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                    
                    header
                    
                    section("Informations nutritionnelles") {
                        
                        NutritionFacts(nutrients: viewModel.nutrients, ringProgress: viewModel.ringProgress, kcalText: viewModel.kcalText, portionLine: viewModel.portionLine)
                        
                    }
                    
                    section("Quantité") { QuantityPicker(viewModel: viewModel, isFocused: $isQuantityFocused) }
                    
                    if !isIngredient {
                        
                        // Capsules avec l'icône de leur repas (F35) : défilement horizontal si elles dépassent
                        section("Repas") {
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                
                                HStack(spacing: Styles.chipSpacing) {
                                    
                                    ForEach(MealType.allCases) { type in
                                        
                                        Chip(title: type.title, icon: type.icon, isSelected: viewModel.mealType == type, tone: .food) { viewModel.mealType = type }
                                        
                                    }
                                    
                                }
                                
                            }
                            .scrollClipDisabled()
                            
                        }
                        
                    }
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .scrollDismissesKeyboard(.interactively)
            .background { Styles.background.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                
                // « Personnaliser » à gauche (maquettes), le bouton principal à droite
                HStack(spacing: Styles.innerSpacing) {
                    
                    if let onRemove {
                        
                        AppButton(title: "Retirer", style: .dangerText, action: onRemove)
                        
                    } else if let onCustomize, !viewModel.food.isMine {
                        
                        AppButton(title: "Personnaliser", style: .secondary, action: onCustomize)
                        
                    }
                    
                    AppButton(title: buttonTitle) {
                        
                        guard let selected = viewModel.makeSelection() else { return }
                        
                        onAdd(selected)
                        
                    }
                    .disabled(!viewModel.canAdd)
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.buttonPadding)
                
            }
            .toolbar {
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                        
                }
                
                ToolbarItemGroup(placement: .keyboard) {
                    
                    Spacer()
                    Button("OK") { isQuantityFocused = false }
                    
                }
                
            }
            
        }
        
    }
    
    // Bouton principal : ajout au repas, ingrédient, ou modification d'une ligne
    private var buttonTitle: String {
        
        if onRemove != nil { return "Enregistrer" }
        
        return isIngredient ? "Ajouter l'ingrédient" : viewModel.addTitle
        
    }
    
    // Emoji de la famille, nom, kcal pour 100 g et famille
    private var header: some View {
        
        HStack(spacing: Styles.innerSpacing) {
            
            Text(viewModel.food.emoji)
                .zakfitFont(Styles.emojiFont)
                .frame(width: emojiSize, height: emojiSize)
                .background(Styles.raisedFill, in: RoundedRectangle(cornerRadius: Styles.emojiRadius))
                .accessibilityHidden(true)
                
            VStack(alignment: .leading, spacing: Styles.textSpacing) {
                
                Text(viewModel.food.name)
                    .zakfitFont(Styles.titleFont)
                    .foregroundStyle(Styles.primaryColor)
                    .accessibilityAddTraits(.isHeader)
                    
                Text(viewModel.food.per100gText)
                    .zakfitFont(Styles.subtitleFont)
                    .foregroundStyle(Styles.secondaryColor)
                    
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
    static let innerSpacing = AppToken.Spacing.s
    static let chipSpacing = AppToken.Spacing.xs3
    static let textSpacing = AppToken.Spacing.xs3
    static let padding = AppToken.Spacing.xl3
    static let buttonPadding = AppToken.Spacing.l
    static let emojiRadius = AppToken.Radius.m
    static let raisedFill = AppColor.Background.raised
    static let background = AppColor.Background.surface
    static let emojiFont = AppFont.Text.emojiLarge
    static let titleFont = AppFont.Title.title1
    static let subtitleFont = AppFont.Text.footnote
    static let labelFont = AppFont.Number.label
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    FoodDetailScreen(food: PreviewFoodService.foods[1], mealType: .lunch, dailyCalories: 1920) { _ in }
    
}
