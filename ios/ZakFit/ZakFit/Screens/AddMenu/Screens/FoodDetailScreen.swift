// Fiche d'un aliment (2ᵉ modale .sheet, par-dessus Ajouter un aliment) : informations nutritionnelles, quantité, repas, « Ajouter au déjeuner ».
// En mode ingrédient (Créer un aliment) : sans repas, « Ajouter l'ingrédient ».
// « Personnaliser » arrive avec F13 (aliment personnalisé).

import SwiftUI

struct FoodDetailScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: FoodDetailViewModel
    @FocusState private var isQuantityFocused: Bool
    
    // Ingrédient d'un aliment à créer : pas de choix du repas
    let isIngredient: Bool
    let onAdd: (SelectedFood) -> Void
    
    @ScaledMetric(relativeTo: .largeTitle) private var emojiSize = AppToken.Scale.primitive56
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    init(food: FoodResponse, mealType: MealType, dailyCalories: Int?, isIngredient: Bool = false, onAdd: @escaping (SelectedFood) -> Void) {
        
        _viewModel = State(initialValue: FoodDetailViewModel(food: food, mealType: mealType, dailyCalories: dailyCalories))
        self.isIngredient = isIngredient
        self.onAdd = onAdd
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                    
                    header
                    
                    section("Informations nutritionnelles") {
                        
                        NutritionFacts(nutrients: viewModel.nutrients, ringProgress: viewModel.ringProgress, kcalText: viewModel.kcalText, portionLine: viewModel.portionLine)
                        
                    }
                    
                    section("Quantité") { quantity }
                    
                    if !isIngredient {
                        
                        section("Repas") {
                            
                            HStack(spacing: Styles.chipSpacing) {
                                
                                ForEach(MealType.allCases) { type in
                                    
                                    Chip(title: type.title, isSelected: viewModel.mealType == type, tone: .food) { viewModel.mealType = type }
                                    
                                }
                                
                            }
                            
                        }
                        
                    }
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .scrollDismissesKeyboard(.interactively)
            .background { Styles.background.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) {
                
                AppButton(title: isIngredient ? "Ajouter l'ingrédient" : viewModel.addTitle) {
                    
                    guard let selected = viewModel.makeSelection() else { return }
                    
                    onAdd(selected)
                    
                }
                .disabled(!viewModel.canAdd)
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
    
    // Quantité : [champ] × [menu des unités] (−) (+), le message dessous
    private var quantity: some View {
        
        VStack(alignment: .leading, spacing: Styles.textSpacing) {
            
            HStack(spacing: Styles.innerSpacing) {
                
                HStack(spacing: Styles.chipSpacing) {
                    
                    // Champ à la largeur de la saisie (texte indicatif court)
                    TextField("0", text: $viewModel.quantityText)
                        .keyboardType(.decimalPad)
                        .focused($isQuantityFocused)
                        .fixedSize()
                        .accessibilityLabel("Quantité")
                    
                    if !viewModel.measure.isGrams {
                        
                        Text("×")
                            .foregroundStyle(Styles.secondaryColor)
                            .accessibilityHidden(true)
                        
                    }
                    
                    // Menu natif des unités prévues pour l'aliment
                    Menu {
                        
                        Picker("Unité", selection: Binding(get: { viewModel.measure }, set: { viewModel.select($0) })) {
                            
                            ForEach(viewModel.measures) { measure in
                                
                                Text(measure.title).tag(measure)
                                
                            }
                            
                        }
                        
                    } label: {
                        
                        HStack {
                            
                            Text(viewModel.measure.title)
                                .lineLimit(1)
                            
                            Spacer(minLength: Styles.textSpacing)
                            
                            AppImage.Icon.chevronsUpDown.image
                                .resizable()
                                .scaledToFit()
                                .frame(width: iconSize, height: iconSize)
                                .foregroundStyle(Styles.secondaryColor)
                                .accessibilityHidden(true)
                            
                        }
                        .contentShape(Rectangle())
                        
                    }
                    .accessibilityLabel("Unité")
                    .accessibilityValue(viewModel.measure.title)
                    
                }
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.primaryColor)
                .padding(.horizontal, Styles.fieldPadding)
                .frame(minHeight: Styles.fieldHeight)
                .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
                .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(viewModel.quantityError == nil ? Styles.fieldBorder : Styles.errorColor, lineWidth: AppToken.Border.thin))
                
                roundButton(.minus, label: "Diminuer la quantité") { viewModel.decrement() }
                    .disabled(!viewModel.canDecrement)
                
                roundButton(.plus, label: "Augmenter la quantité") { viewModel.increment() }
                
            }
            
            if let error = viewModel.quantityError {
                
                Text(error)
                    .zakfitFont(Styles.errorFont)
                    .foregroundStyle(Styles.errorColor)
                
            }
            
        }
        
    }
    
    // Bouton rond 44 pt (composant IconButton, Flat)
    private func roundButton(_ icon: AppImage.Icon, label: String, action: @escaping () -> Void) -> some View {
        
        Button(action: action) {
            
            icon.image
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(Styles.primaryColor)
                .frame(width: Styles.touchTarget, height: Styles.touchTarget)
                .background(Styles.raisedFill, in: Circle())
            
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        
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
    static let fieldPadding = AppToken.Spacing.l
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldFill = AppColor.Field.fill
    static let fieldBorder = AppColor.Border.field
    static let touchTarget = AppToken.Size.touchTarget
    static let emojiRadius = AppToken.Radius.m
    static let raisedFill = AppColor.Background.raised
    static let background = AppColor.Background.surface
    static let emojiFont = AppFont.Text.emojiLarge
    static let titleFont = AppFont.Title.title1
    static let subtitleFont = AppFont.Text.footnote
    static let labelFont = AppFont.Number.label
    static let valueFont = AppFont.Text.body
    static let errorFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let tertiaryColor = AppColor.Text.tertiary
    static let errorColor = AppColor.Status.dangerText
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    FoodDetailScreen(food: PreviewFoodService.foods[1], mealType: .lunch, dailyCalories: 1920) { _ in }
    
}
