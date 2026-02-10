public with sharing class Handler_CaseRecord {

	private static Set<Id> processedIds; 
	private Boolean isExecuting;

	List<CaseRecord__c> caseRecords = new List<CaseRecord__c>();

	public Handler_CaseRecord(Boolean isExecuting) {
		this.isExecuting = isExecuting;
		if (processedIds == null) {
			processedIds = new Set<Id>();
		}
	}

	public void onBeforeInsert(List<CaseRecord__c> triggerNew) {
		getExpedienteCustomNames(triggerNew);
	}

	public void onBeforeUpdate(List<CaseRecord__c> triggerOld , List<CaseRecord__c> triggerNew, Map<Id, CaseRecord__c> triggerOldMap , Map<Id, CaseRecord__c> triggerNewMap) {
        if (mustBeExecuted(triggerNewMap.keySet())) {
            // Any methods that should NOT be executed more than once
        }
        determineTaskType(triggerOldMap, triggerNewMap);
		checkConflictingDates(triggerOldMap, triggerNewMap);
		incrementArchived(triggerOldMap, triggerNewMap);
    }

    public void onBeforeDelete(List<CaseRecord__c> triggerOld , Map<Id, CaseRecord__c> triggerOldMap) {
    }

	public void onAfterInsert(List<CaseRecord__c> triggerNew, Map<Id, CaseRecord__c> triggerNewMap) {	
	}

	public void onAfterUpdate(List<CaseRecord__c> triggerOld , List<CaseRecord__c> triggerNew , Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap) {
        for (CaseRecord__c area : triggerNew) {
        }
        if (mustBeExecuted(triggerNewMap.keySet())) {
            // Any methods that should NOT be executed more than once
        }
    }

    public void onAfterDelete(List<CaseRecord__c> triggerOld , Map<Id, CaseRecord__c> triggerOldMap) {
    	updateExpedienteCustomNameCounters(triggerOld);
    }

    public void onAfterUndelete(List<CaseRecord__c> triggerNew) {
    }

    private Boolean mustBeExecuted(Set<Id> ids){
        //In a Before context we have to verify that these IDS have not been processed yet But not add them to the Set or the after won't fire. 
        if (Trigger.isBefore) {
            if (processedIds.containsAll(ids)) {
                return false; //If set contains Ithese DS then it run on an After in a previous execution within the same context.  
            } else {
                return true;  
            } 
        } else {
            if (!processedIds.containsAll(ids)) {
                processedIds.addAll(ids); 
                return true;  
            } else {
                return false; 
            }
        } 
    }

//##############################################################################################################################################################################################
//############################################################################ BUSINESS METHODS ################################################################################################
//##############################################################################################################################################################################################

	private Boolean isSeguridad(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Seguridad Social: Alta médica') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Seguridad Social: Genérico') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Seguridad Social: Incapacidad') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Seguridad Social: Revisión Incapacidad') );
	}

	private Boolean isLaboral(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Laboral: Impugnación sanción') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Laboral: Despido'));
	}

	private Boolean isCivil(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Civil: Verbal') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Civil: Ordinario') ||
			 	recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Civil: Monitorio'));
	}

	private Boolean isCompatibilidadTrabajo(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Compatibilidad trabajo'));
	}

	private Boolean isConsultoriaPrivada(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Consultoria Privada'));
	}

	private Boolean isJubilacion(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Jubilación'));
	}

	private Boolean isRevisionOficio(Map<ID, Schema.RecordTypeInfo> recordTypes, CaseRecord__c record) {
		return (recordTypes.get(record.recordTypeID).getName().containsIgnoreCase('Revision oficio'));
	}

	private void getExpedienteCustomNames(List<CaseRecord__c> triggerNew) {
		Map<ID, Schema.RecordTypeInfo> recordTypes = CaseRecord__c.sObjectType.getDescribe().getRecordTypeInfosById();
		Counter_del2__c counter = Counter_del2__c.getOrgDefaults();
		Set<Id> expedienteIds = new Set<Id>();
		Map<Id, CaseRecord__c> originalCaseRecords = new Map<Id, CaseRecord__c>();
		for ( CaseRecord__c record : triggerNew ) {
			if (record.RelatedToCaseRecord__c != null) {
				originalCaseRecords.put(record.Id, record);
				expedienteIds.add(record.RelatedToCaseRecord__c);
			} else {
				if( isSeguridad(recordTypes, record) ) {
			        record.CustomName__c = 'SS ' + System.Today().year() + '/' + counter.SS__c.intValue();
			        caseRecords.add(record);
			        counter.SS__c = counter.SS__c + 1;
		        }
		        if ( isLaboral(recordTypes, record) ) {
		        	record.CustomName__c = 'LA ' + System.Today().year() + '/' + counter.LA__c.intValue();
			        caseRecords.add(record);
			        counter.LA__c = counter.LA__c + 1;
		        }
		        if ( isCivil(recordTypes, record) ) {
		        	record.CustomName__c = 'CI ' + System.Today().year() + '/' + counter.CI__c.intValue();
			        caseRecords.add(record);
			        counter.CI__c = counter.CI__c + 1;
		        }
				if ( isCompatibilidadTrabajo(recordTypes, record) ) {
		        	record.CustomName__c = 'CO ' + System.Today().year() + '/' + counter.CO__c.intValue();
			        caseRecords.add(record);
			        counter.CO__c = counter.CO__c + 1;
		        }
				if ( isConsultoriaPrivada(recordTypes, record) ) {
		        	record.CustomName__c = 'CP ' + System.Today().year() + '/' + counter.CP__c.intValue();
			        caseRecords.add(record);
			        counter.CP__c = counter.CP__c + 1;
		        }
				if ( isJubilacion(recordTypes, record) ) {
		        	record.CustomName__c = 'JUB ' + System.Today().year() + '/' + counter.JUB__c.intValue();
			        caseRecords.add(record);
			        counter.JUB__c = counter.JUB__c + 1;
		        }
				if ( isRevisionOficio(recordTypes, record) ) {
		        	record.CustomName__c = 'RO ' + System.Today().year() + '/' + counter.RO__c.intValue();
			        caseRecords.add(record);
			        counter.RO__c = counter.RO__c + 1;
		        }
			}
	    }
	    Map<Id, CaseRecord__c> relatedCaseRecords = CaseRecordRepository.getCaseRecordsByIds(expedienteIds);
	    for (CaseRecord__c record : originalCaseRecords.values()) {
	    	CaseRecord__c related = relatedCaseRecords.get(record.RelatedToCaseRecord__c);
	    	if (related != null) {
				record.CustomName__c = getincrementedCustomName(related.CustomName__c);
	    	}
	    }
		update counter;
	}
	private String getincrementedCustomName(String inputName) {
		String regex = '[^.]+$';
		Matcher regexMatcher = Pattern.compile(regex).matcher(inputName);
		String replacedMessage;
		if (regexMatcher.find()) {
			try {
				Integer counter = Integer.valueOf(regexMatcher.group()); 
				counter ++;
			   	replacedMessage = inputName.replaceAll(regex, String.valueOf(counter));
			} catch(Exception e) {
			    replacedMessage = inputName + '.2';
			}
		} else {
            replacedMessage = inputName + '2';
        }
		return replacedMessage;
	}

	private void updateExpedienteCustomNameCounters(List<CaseRecord__c> triggerOld) {
		Map<ID, Schema.RecordTypeInfo> recordTypes = CaseRecord__c.sObjectType.getDescribe().getRecordTypeInfosById();
		Counter_del2__c counter = Counter_del2__c.getOrgDefaults();
		for( CaseRecord__c record : triggerOld ) {
			if( isSeguridad(recordTypes, record) ) {
		        counter.SS__c = counter.SS__c - 1;
	        }
	        if ( isLaboral(recordTypes, record) ) {
		        counter.LA__c = counter.LA__c - 1;
	        }
	        if ( isCivil(recordTypes, record) ) {
		        counter.CI__c = counter.CI__c - 1;
	        }
			if ( isCompatibilidadTrabajo(recordTypes, record) ) {
		        counter.COMPA__c = counter.COMPA__c - 1;
	        }
			if ( isConsultoriaPrivada(recordTypes, record) ) {
		        counter.CP__c = counter.CP__c - 1;
	        }
			if ( isJubilacion(recordTypes, record) ) {
		        counter.JUB__c = counter.JUB__c - 1;
	        }
			if ( isRevisionOficio(recordTypes, record) ) {
		        counter.RO__c = counter.RO__c - 1;
	        }
	    }
		update counter;
	}

	
	private void incrementArchived(Map<Id,CaseRecord__c> triggerOldMap, Map<Id,CaseRecord__c> triggerNewMap) {
		for (Id expedienteId : triggerNewMap.keySet() ) {
			if ( isArchived(triggerOldMap, triggerNewMap, expedienteId) ) {
				Counter_del2__c counter = Counter_del2__c.getOrgDefaults();
				CaseRecord__c record = triggerNewMap.get(expedienteId);
				record.FileNumber__c = String.valueOf(Integer.valueOF(counter.Archivo__c));
				counter.Archivo__c ++;
				update counter;
			}
		}
	}

	private void determineTaskType(Map<Id,CaseRecord__c> triggerOldMap, Map<Id,CaseRecord__c> triggerNewMap) {
		for (Id expedienteId : triggerNewMap.keySet() ) {
			/*if ( isResolucionINSSTrue(triggerOldMap, triggerNewMap, expedienteId) ) {
				Date expirationDate;
				if (triggerNewMap.get(expedienteId).AppealBusinessDays__c != null) {
					expirationDate = addBusinessDays(triggerNewMap.get(expedienteId).FirstNotificationDate__c, 
					triggerNewMap.get(expedienteId).AppealBusinessDays__c.intValue());
				} 
				Id responsible = triggerNewMap.get(expedienteId).Lawyer__c;
				if (expirationDate != null && responsible != null) {
					insertTask(expedienteId, 'Reclamación previa', 'Reclamación previa', expirationDate, responsible);
				}
			}*/
			if ( isResolucionINSSRPTrue(triggerOldMap, triggerNewMap, expedienteId) ) {
				Date expirationDate; 
				if (triggerNewMap.get(expedienteId).AppealBusinessDays2Resolution__c != null) {
					expirationDate = addBusinessDays(triggerNewMap.get(expedienteId).SecondResolutionDate__c, 
					triggerNewMap.get(expedienteId).AppealBusinessDays2Resolution__c.intValue());
				}
				Id responsible = triggerNewMap.get(expedienteId).Lawyer__c;
				if (expirationDate != null && responsible != null) {
					insertTask(expedienteId, 'Demanda', 'Demanda', expirationDate, responsible);
				}
			}
			if ( isdiligenciaDeOrdenacionPresentadoRS(triggerOldMap, triggerNewMap, expedienteId) ) {
				Date expirationDate;
				if (triggerNewMap.get(expedienteId).AppealBusinessDaysRS__c != null) {
					expirationDate = addBusinessDays(triggerNewMap.get(expedienteId).NotificationDateRS__c, 
					triggerNewMap.get(expedienteId).AppealBusinessDaysRS__c.intValue());
				} 
				Id responsible = triggerNewMap.get(expedienteId).Lawyer__c;
				if (expirationDate != null && responsible != null) {
					insertTask(expedienteId, 'Recurso de suplicación', 'Recurso de suplicación', expirationDate, responsible);
				}
			}
		}
	}

	private void checkConflictingDates(Map<Id,CaseRecord__c> triggerOldMap, Map<Id, CaseRecord__c> triggerNewMap) {
		Map<Id, List<CaseRecord__c>> layerIdByTheirCaseRecords = new Map<Id, List<CaseRecord__c>>();
		Set<Id> lawyerIds = new Set<Id>();

		for (Id recId : triggerNewMap.keySet()) {
			lawyerIds.add(triggerNewMap.get(recId).Lawyer__c);
		}
		List<CaseRecord__c> records = [
			SELECT Id, TrialDate__c, Lawyer__c, CustomName__c
			FROM CaseRecord__c
			WHERE Lawyer__c IN: lawyerIds 
			AND Id NOT IN: triggerNewMap.keySet()
		];
		for (Id lawyerId : lawyerIds) {
			List<CaseRecord__c> caseRecords = new List<CaseRecord__c>();
			for (CaseRecord__c record : records) {
				if (record.Lawyer__c == lawyerId) {
					caseRecords.add(record);
				}
			}
			layerIdByTheirCaseRecords.put(lawyerId, caseRecords);
		}
		for (Id expedienteId : triggerNewMap.keySet() ) {
			if ( hasHearingDay(triggerOldMap, triggerNewMap, expedienteId) ) {
				String message = getConflictingTaskMessage(triggerNewMap.get(expedienteId).Lawyer__c, layerIdByTheirCaseRecords, triggerNewMap);
				if (message != '') {
					createConflictingTask(triggerNewMap.get(expedienteId).Lawyer__c, expedienteId, message);
				}
			}
		}
	}

	private static String getConflictingTaskMessage(Id lawyerId, Map<Id, List<CaseRecord__c>> lawyerIdByTheirCaseRecords, Map<Id, CaseRecord__c> triggerNewMap) {
		Map<Date, Set<String>> caseRecordDateByrecordIds = new Map<Date, Set<String>>();
		List<CaseRecord__c> temporaryCaseRecordList = lawyerIdByTheirCaseRecords.get(lawyerId); 
		for( CaseRecord__c firstRecord : triggerNewMap.values() ) {
			if (firstRecord.TrialDate__c != null) {
				for (Integer q = 0; q < temporaryCaseRecordList.size(); q++) {
					CaseRecord__c secondRecord = temporaryCaseRecordList.get(q);
				  	DateTime firstRecordTrialDateTime = firstRecord.TrialDate__c;
					Date firstTrialDate = date.newinstance(firstRecordTrialDateTime.year(), firstRecordTrialDateTime.month(), firstRecordTrialDateTime.day());
					if (secondRecord.TrialDate__c != null) {
		    			DateTime secondRecordTrialDateTime = secondRecord.TrialDate__c;
		    			Date secondTrialDate = date.newinstance(secondRecordTrialDateTime.year(), secondRecordTrialDateTime.month(), secondRecordTrialDateTime.day());
						if (firstTrialDate == secondTrialDate ) {
							Set<String> duplicatingCaseRecordIds = new Set<String>();
							duplicatingCaseRecordIds.add( secondRecord.CustomName__c );
							duplicatingCaseRecordIds.add( firstRecord.CustomName__c );
							if (caseRecordDateByrecordIds.get(firstTrialDate) != null) {
								duplicatingCaseRecordIds.addAll( caseRecordDateByrecordIds.get(firstTrialDate) ) ;
							} 
							caseRecordDateByrecordIds.put(firstTrialDate, duplicatingCaseRecordIds);
						}
					}
				}
			}
		}
		String message = getSubjectMessage(caseRecordDateByrecordIds);
		return message;
	}

	private static String getSubjectMessage(Map<Date, Set<String>> caseRecordDateByrecordIds) {
		String message = '';
		for ( Date conflictingDate : caseRecordDateByrecordIds.keySet() ) {
			if ( caseRecordDateByrecordIds.get(conflictingDate).size() >= 0 ) {
				message += 'Estos expedientes tienen fechas de juicio conflictivas (' + conflictingDate.format() + '): ' + '\n';
				for (String customName : caseRecordDateByrecordIds.get(conflictingDate)) {
					message += customName + ', ';
				}
			}
		}
		if (message != '') {
			message = message.substring(0, message.length() - 2) + '.';
		}
		return message;
	}

	private static void createConflictingTask(Id lawyerId, Id expedienteId, String message) {
		Task t = new Task();
		t.OwnerId = lawyerId;
		t.Subject = 'Valorar juicios coincidentes';
		t.Status = 'Open';
		t.Priority = 'High';
		t.Description = message;
		insert t;
	}

	private static boolean isHearingDayConflicting(Id lawyerId, Map<Id, List<CaseRecord__c>> lawyerIdByTheirCaseRecords) {
		Set<Datetime> courtDates = new Set<Datetime>();
		Boolean isConflicting = false;
		for( CaseRecord__c record : lawyerIdByTheirCaseRecords.get(lawyerId) ) {
			if (!courtDates.contains(record.TrialDate__c)) {
				courtDates.add( record.TrialDate__c );
			} else {
				isConflicting = true;
			}
		}
		return isConflicting;
	}

	private static Boolean isArchived(Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap, Id expedienteId) {
		return (
			triggerNewMap.get(expedienteId).Situation__c == 'Archivado' && 
			triggerOldMap.get(expedienteId).Situation__c != triggerNewMap.get(expedienteId).Situation__c
		);
	}

	private static Boolean hasHearingDay(Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap, Id expedienteId) {
		return (
			triggerNewMap.get(expedienteId).TrialDate__c != null && 
			triggerOldMap.get(expedienteId).TrialDate__c != triggerNewMap.get(expedienteId).TrialDate__c
		);
	}

	private static Boolean isResolucionINSSTrue(Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap, Id expedienteId) {
		return (
			triggerNewMap.get(expedienteId).INSSResolution__c && 
			triggerOldMap.get(expedienteId).INSSResolution__c != triggerNewMap.get(expedienteId).INSSResolution__c
		);
	}

	private static Boolean isResolucionINSSRPTrue(Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap, Id expedienteId) {
		return (
			triggerNewMap.get(expedienteId).INSSRPResolution__c && 
			triggerOldMap.get(expedienteId).INSSRPResolution__c != triggerNewMap.get(expedienteId).INSSRPResolution__c
		);
	}

	private static Boolean isdiligenciaDeOrdenacionPresentadoRS(Map<Id,CaseRecord__c> triggerOldMap , Map<Id,CaseRecord__c> triggerNewMap, Id expedienteId) {
		return (
			triggerNewMap.get(expedienteId).DiligenceOrdinationPresentedRS__c && 
			triggerOldMap.get(expedienteId).DiligenceOrdinationPresentedRS__c != triggerNewMap.get(expedienteId).DiligenceOrdinationPresentedRS__c
		);
	}

	private static void insertTask(Id expedienteId, String subject, String taskType, Date expirationDate, Id responsible) {
		Task task = new Task();
		task.ActivityDate = expirationDate;
		task.OwnerId = responsible; 
		task.Status = 'Open';
		task.Subject = subject;
		task.Priority = 'Normal';
		task.TaskType__c = taskType;
		task.WhatId = expedienteId;
		insert task;
	}

	private static Date addBusinessDays(Date StartDate, Integer BusinessDaysToAdd) {
	  	Date finalDate = StartDate;
	  	integer direction = 0;
	    if (BusinessDaysToAdd < 0) {
	        direction = direction -1;
	    } else {
	        direction = direction +1;
	    }
	    while(BusinessDaysToAdd != 0) {
	        finalDate = finalDate.AddDays(1);
	        if ( isWeekDay(finalDate) && !isAugust(finalDate) ) {
	            BusinessDaysToAdd -= direction;
	        }
	    }
	    return finalDate;
	}

	private static Boolean isWeekDay(Date dateParam) {
	    boolean result = false;
	    Date startOfWeek = dateParam.toStartOfWeek();
	    DateTime myDateTime = (DateTime) dateParam;
	    String dayOfWeek = myDateTime.format('E');
	    if (dayOfWeek == 'Mon' || dayOfWeek == 'Tue' || dayOfWeek == 'Wed' || dayOfWeek == 'Thu' || dayOfWeek == 'Fri') {
	        result = true;
	    }
	    return result;
	} 

	private static Boolean isAugust(Date dateParam) {
	    boolean result = false;
	    Integer month = dateParam.month();
	    if (month == 8) {
	        result = true;
	    }
	    return result;
	}

}