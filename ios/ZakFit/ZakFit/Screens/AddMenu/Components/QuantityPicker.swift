// Quantité de la fiche (composants Select et IconButton) : [champ] × [menu des unités] (−) (+), le message dessous ; partagée par la fiche et Aliment personnalisé.

import SwiftUI

struct QuantityPicker: View {
    
    @Bindable var viewModel: FoodDetailViewModel
    var isFocused: FocusState<Bool>.Binding
    
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.textSpacing) {
            
            HStack(spacing: Styles.innerSpacing) {
                
                HStack(spacing: Styles.chipSpacing) {
                    
                    // Champ à la largeur de la saisie (texte indicatif court)
                    TextField("0", text: $viewModel.quantityText)
                        .keyboardType(.decimalPad)
                        .focused(isFocused)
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
    
}

fileprivate struct Styles {
    
    static let innerSpacing = AppToken.Spacing.s
    static let chipSpacing = AppToken.Spacing.xs3
    static let textSpacing = AppToken.Spacing.xs3
    static let fieldPadding = AppToken.Spacing.l
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldFill = AppColor.Field.fill
    static let fieldBorder = AppColor.Border.field
    static let touchTarget = AppToken.Size.touchTarget
    static let raisedFill = AppColor.Background.raised
    static let valueFont = AppFont.Text.body
    static let errorFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let errorColor = AppColor.Status.dangerText
    
}

#Preview {
    
    @Previewable @FocusState var isFocused: Bool
    
    QuantityPicker(viewModel: FoodDetailViewModel(food: PreviewFoodService.foods[1], mealType: .lunch, dailyCalories: 1920), isFocused: $isFocused)
        .padding()
        .background(AppColor.Background.surface)
    
}
