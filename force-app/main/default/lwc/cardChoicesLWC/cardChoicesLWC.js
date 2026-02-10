import { LightningElement, api, track } from 'lwc';

export default class CardChoicesLWC extends LightningElement {
    @api title;
    @api subtitle;
    @api footnote;
    @api topMargin;
    @api bottomMargin;
    @api maxCardsPerRow;

    @track _choicesRaw = [];
    @track _selectedValue;

    @api
    get selectedValue() {
        return this._selectedValue;
    }

    set selectedValue(value) {
        this._selectedValue = value;
        this.updateChoiceSelection();
    }

    @api
    set choices(value) {
        try {
            const parsed = typeof value === 'string' ? JSON.parse(value) : value;
            this._choicesRaw = parsed || [];
            this.normalizeChoices();
        } catch (e) {
            console.error('Error parsing choices JSON', e);
            this._choicesRaw = [];
        }
    }

    get choices() {
        return this._choicesRaw;
    }

    get computedContainerStyle() {
        const top = this.topMargin || '1rem';
        const bottom = this.bottomMargin || '2rem';
        return `margin-top: ${top}; margin-bottom: ${bottom};`;
    }

    get computedGridWidth() {
        const cards = parseInt(this.maxCardsPerRow, 10);
        const valid = Number.isInteger(cards) && cards > 0;
        const count = valid ? cards : 5;
        return `max-width: calc(200px * ${count} + 4rem);`;
    }

    normalizeChoices() {
        const iconClass = size => `icon-svg size-${size?.replace('px', '') || '32'}`;

        this._choicesRaw = this._choicesRaw.map(choice => {
            const iconType = choice.iconType || 'emoji';
            const finalIconSize = choice.iconSize || 'small';
            const isSelected = choice.value === this._selectedValue;

            const isVisible = typeof choice.visibleIf === 'undefined' ? true : !!choice.visibleIf;
            const isEnabled = typeof choice.enabledIf === 'undefined' ? true : !!choice.enabledIf;
            const disabledMessage = choice.disabledMessage || '';
            const emojiSize = choice.emojiSize || '2rem';
            const labelSize = choice.labelSize || '1rem';
            const showIcon = typeof choice.showIcon === 'undefined' ? true : !!choice.showIcon;
            const forceFootnote = !!choice.forceFootnote;
            const isHorizontal = choice.layout === 'horizontal';

            return {
                ...choice,
                isSelected,
                visibleIf: isVisible,
                enabledIf: isEnabled,
                disabledMessage,
                emojiSize,
                labelSize,
                emojiStyle: `font-size: ${emojiSize}`,
                labelStyle: `font-size: ${labelSize}`,
                showIcon,
                forceFootnote,
                contentClass: [
                    'choice-content',
                    isHorizontal ? 'horizontal' : ''
                ].join(' ').trim(),
                cssClass: [
                    'choice-card',
                    'slds-box',
                    'slds-p-around_medium',
                    'slds-m-around_x-small',
                    isSelected ? 'selected' : '',
                    !isEnabled ? 'disabled' : ''
                ].join(' ').trim(),
                isEmoji: iconType === 'emoji',
                isLightning: iconType === 'lightning',
                isExternalSvg: iconType === 'externalSvg',
                finalIconSize,
                iconClass: iconType === 'externalSvg' ? iconClass(choice.iconSize) : '',
                computedStyle: iconType === 'externalSvg' ? this.buildIconStyle(choice.iconSize) : ''
            };
        });
    }

    buildIconStyle = (size) => {
        const parsed = size?.replace('px', '') || '32';
        return `width: ${parsed}px; height: ${parsed}px;`;
    }

    handleChoiceSelection(event) {
        const value = event.currentTarget.dataset.id;
        const selected = this._choicesRaw.find(c => c.value === value);
        if (!selected || !selected.enabledIf) return;
        this._selectedValue = value;
        this.updateChoiceSelection();
    }

    updateChoiceSelection() {
        this._choicesRaw = this._choicesRaw.map(choice => ({
            ...choice,
            isSelected: choice.value === this._selectedValue,
            cssClass: [
                'choice-card',
                'slds-box',
                'slds-p-around_medium',
                'slds-m-around_x-small',
                choice.value === this._selectedValue ? 'selected' : '',
                !choice.enabledIf ? 'disabled' : ''
            ].join(' ').trim()
        }));
    }
}