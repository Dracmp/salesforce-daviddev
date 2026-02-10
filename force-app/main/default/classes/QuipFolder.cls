public with sharing class QuipFolder {

	public static String getFolderId(SObject record, QuipOauth__c settings) {
        String objectName = record.getSObjectType().getDescribe().getName();
        if (objectName.equalsIgnoreCase(QuipCallout.ACCOUNT_TYPE)) {
            return settings.Account__c;
        } else if (objectName.equalsIgnoreCase(QuipCallout.OPPORTUNITY_TYPE)) {
            return settings.Opportunity__c;
        } else if (objectName.equalsIgnoreCase(QuipCallout.CASERECORD_TYPE)) {
            CaseRecord__c expediente = (CaseRecord__c) record;
            if (expediente.recordTypeId == settings.RT_Civil_Monitorio__c) {
                if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Civil_Monitorio_Estudio__c;
                } else if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Petición inicial monitorio')) {
                    return settings.Civil_Monitorio_Petici_n_inicial_monito__c;
                } else if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Oposición')) {
                    return settings.Civil_Monitorio_Oposici_n__c;
                } else if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Impugnación')) {
                    return settings.Civil_Monitorio_Impugnaci_n__c;
                } else if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Civil_Monitorio_Sentencia__c;
                } else if (expediente.CivilMonitorioPhases__c.equalsIgnoreCase('Incomparecencia y despacho ejecución')) {
                    return settings.Civil_Monitorio_Incomparecencia__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Civil_Ordinario__c) {
                if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Civil_Estudio__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Presentación demanda')) {
                    return settings.Civil_Presentaci_n_demanda__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Civil_Admisi_n__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Contestación demanda')) {
                    return settings.Civil_Contestaci_n_demanda__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Audiencia previa')) {
                    return settings.Civil_Audiencia_previa__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Juicio')) {
                    return settings.Civil_Juicio__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Civil_Sentencia__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Recurso apelación')) {
                    return settings.Civil_Recurso_apelaci_n__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Impugnación recurso apelación')) {
                    return settings.Civil_Impugnaci_n_recurso_apelaci_n__c;
                } else if (expediente.CivilOrdinaryPhases__c.equalsIgnoreCase('Sentencia Audiencia provincial')) {
                    return settings.Civil_Sentencia_Audiencia_provincial__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Civil_Verbal__c) {
                if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Civil_Verbal_Estudio__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Presentación demanda')) {
                    return settings.Civil_Verbal_Presentaci_n_demanda__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Civil_Verbal_Admisi_n__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Contestación demanda')) {
                    return settings.Civil_Verbal_Contestaci_n_demanda__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Juicio')) {
                    return settings.Civil_Verbal_Juicio__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Civil_Verbal_Sentencia__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Recurso apelación')) {
                    return settings.Civil_Verbal_Recurso_apelaci_n__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Impugnación recurso apelación')) {
                    return settings.Civil_Verbal_Impugnaci_n_recurso_apelac__c;
                } else if (expediente.CivilVerbalPhases__c.equalsIgnoreCase('Sentencia Audiencia provincial')) {
                    return settings.Civil_Verbal_Sentencia_audiencia_provin__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } 
            else if (expediente.recordTypeId == settings.RT_Laboral_Despido__c) {
                if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Laboral_Despido_Estudio__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Carta despido')) {
                    return settings.Laboral_Despido_Carta_despido__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Papeleta conciliación')) {
                    return settings.Laboral_Despido_Papeleta_conciliaci_n__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Demanda')) {
                    return settings.Laboral_Despido_Demanda__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Conciliación previa')) {
                    return settings.Laboral_Despido_Conciliaci_n_previa__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Admisión a trámite')) {
                    return settings.Laboral_Despido_Admisi_n_a_tr_mite__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Juicio')) {
                    return settings.Laboral_Despido_Juicio__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Laboral_Despido_Sentencia__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Recurso de suplicación')) {
                    return settings.Laboral_Despido_Recurso_de_suplicaci_n__c;
                } else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Sentencia final')) {
                    return settings.Laboral_Despido_Sentencia_final__c;
                }else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Recurso de casación')) {
                    return settings.Laboral_Despido_Admisi_n_a_tr_mite__c;
                }else if (expediente.LaborDismissalPhases__c.equalsIgnoreCase('Conciliación y demanda')) {
                    return settings.Laboral_Despido_Sentencia_final__c;
                }else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Laboral_Impugnaci_n_sanci_n__c) {
                if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Estudio__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Carta despido')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Carta_despi__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Papeleta conciliación')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Papeleta_co__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Demanda')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Demanda__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Conciliación previa')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Conciliaci__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Admisión a trámite')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Admisi_n_a__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Juicio')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Juicio__c;
                } else if (expediente.LaborSanctionImpugnationPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Laboral_Impugnaci_n_sanci_n_Sentencia__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Seguridad_Social_Alta_m_dica__c) {
                if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Seguridad_Social_Alta_m_dica_Estudio__c;
                } else if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Presentación reclamación previa')) {
                    return settings.Seguridad_Social_Alta_m_dica_reclamaci__c;
                } else if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Resolución')) {
                    return settings.Seguridad_Social_Alta_m_dica_Resoluci_n__c;
                } else if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Presentación demanda')) {
                    return settings.Seguridad_Social_Alta_m_dica_Presentaci__c;
                } else if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Seguridad_Social_Alta_m_dica_Admisi_n__c;
                } else if (expediente.SSMedicalDischargePhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Seguridad_Social_Alta_m_dica_Sentencia__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Seguridad_Social_Gen_rico__c) {
                if (expediente.SSGenericPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Seguridad_Social_Gen_rico_Estudio__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Presentación solicitud')) {
                    return settings.Seguridad_Social_Gen_rico_Presentaci_n__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Resolución')) {
                    return settings.Seguridad_Social_Gen_rico_Resoluci_n__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Presentación demanda')) {
                    return settings.Seguridad_Social_Gen_rico_demanda__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Seguridad_Social_Gen_rico_Admisi_n__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Seguridad_Social_Gen_rico_Sentencia__c;
                } else if (expediente.SSGenericPhases__c.equalsIgnoreCase('Recurso suplicación')) {
                    return settings.Seguridad_Social_Gen_rico_Recurso_supli__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Seguridad_Social_Incapacidad__c) {
                if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Seguridad_Social_Incapacidad_Estudio__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Presentación solicitud')) {
                    return settings.Seguridad_Social_Incapacidad_Presentaci__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Resolución')) {
                    if ( isEC(expediente) ) {
                        return settings.Seguridad_Social_Incapacidad_Res_EC__c;
                    } else {
                        return settings.Seguridad_Social_Incapacidad_Res_AT__c;
                    }
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Presentación demanda')) {
                    if ( isEC(expediente) ) {
                    	return settings.Seguridad_Social_Incapacidad_Pres_EC__c;
                	} else {
                    	return settings.Seguridad_Social_Incapacidad_Pres_AT__c;
                	}
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Seguridad_Social_Incapacidad_Admisi_n__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Seguridad_Social_Incapacidad_Sentencia__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Recurso suplicación')) {
                    return settings.Seguridad_Social_Incapacidad_Recurso_su__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Caso ganado')) {
                    return settings.Seguridad_Social_Incapacidad_ganado__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Caso perdido')) {
                    return settings.Seguridad_Social_Incapacidad_perdido__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else if (expediente.recordTypeId == settings.RT_Seguridad_Social_Revisi_n_Incapacida__c) {
                if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Estudio')) {
                    return settings.Seguridad_Social_Revisi_n_Estudio__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Presentación solicitud')) {
                    return settings.Seguridad_Social_Revisi_n_Presentaci_n__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Resolución')) {
                    if ( isEC(expediente) ) {
                        return settings.SSRIREC__c;
                    } else {
                        return settings.SSRIRAT__c;
                    }
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Presentación demanda')) {
                	if ( isEC(expediente) ) {
                    	return settings.Seguridad_Social_Revisi_n_Pres_EC__c;
                	} else {
                    	return settings.Seguridad_Social_Revisi_n_Pres_AT__c;
                	}
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Admisión')) {
                    return settings.Seguridad_Social_Revisi_n_Admisi_n__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Sentencia')) {
                    return settings.Seguridad_Social_Revisi_n_Sentencia__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Recurso suplicación')) {
                    return settings.Seguridad_Social_Revisi_n_Recurso_supli__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Caso ganado')) {
                    return settings.Seguridad_Social_Revisi_n_ganado__c;
                } else if (expediente.SSDisabilityPhases__c.equalsIgnoreCase('Caso perdido')) {
                    return settings.Seguridad_Social_Revisi_n_perdido__c;
                } else {
                    throw new CustomException('Wrong expediente phase.');
                }
            } else  {
                throw new CustomException('Record type not found');
            }
        } else {
            throw new CustomException('Unknown object name.');
        }
    }

    private static Boolean isEC(CaseRecord__c expediente) {
    	return (
    		expediente.CauseOfDisability__c == 'enfermedad común' ||
    		expediente.CauseOfDisability__c == 'accidente no laboral'
    	);
    }
}