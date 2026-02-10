public with sharing class RevisoMapper {
    
    private static final List<Integer> DEFAULT_LINE_CODES = new List<Integer>{1,2,8};
    private static final String DEFAULT_BANK_ACCOUNT = '572000000';
    private static final String STRIPE_FEES_ACCOUNT = '626000001';
    
    public static String buildCustomerBody(IntegrationRevisoController.PaymentDTO d) {
        return JSON.serialize(new Map<String,Object>{
            'name'                  => d.customerName,
            'address'               => d.customerAddress,
            'city'                  => d.customerCity,
            'country'               => d.customerCountry,
            'postalCode'            => d.customerPostal,
            'email'                 => d.customerEmail,
            'telephoneAndFaxNumber' => d.customerPhone,
            'currency'              => d.currencyCode,
            'corporateIdentificationNumber'  => d.customerDni,
            'customerGroup'         => new Map<String,Integer>{
                'customerGroupNumber' => 1
            },
            'vatZone'               => new Map<String,Integer>{
                'vatZoneNumber'      => 1
            },
            'paymentTerms'          => new Map<String,Integer>{
                'paymentTermsNumber' => 5
            },
            'vatNumber'             => d.customerDni
        });
    }
    
    public static String buildWebCustomerBody(IntegrationRevisoController.PaymentDTO d) {
        return JSON.serialize(new Map<String,Object>{
            'name' => d.customerName,
            'currency'              => d.currencyCode,
            'email' => d.customerEmail,
            'telephoneAndFaxNumber' => d.customerPhone,
            'customerGroup'         => new Map<String,Integer>{
                'customerGroupNumber' => 1
            },
            'vatZone'               => new Map<String,Integer>{
                'vatZoneNumber'      => 1
            },
            'paymentTerms'          => new Map<String,Integer>{
                'paymentTermsNumber' => 5
            }
        });
    }
    
    public static String buildInvoiceBody(IntegrationRevisoController.PaymentDTO d) {
        String isoDate = formatDateToString(d.invoiceDate);
        Decimal baseAmount       = (d.amount != null) ? d.amount.abs() : 0;
        Integer sign             = d.isRefund ? -1 : 1;
        
        Decimal vatRate          = 21.0;
        Decimal amountWithoutVAT = (baseAmount / 1.21).setScale(2, RoundingMode.HALF_UP) * sign;
        Decimal vatAmount        = (Math.abs(amountWithoutVAT) * (vatRate / 100)).setScale(2, RoundingMode.HALF_UP) * sign;
        Decimal grossAmount      = (amountWithoutVAT + vatAmount).setScale(2, RoundingMode.HALF_UP);
        
        Integer numberSeries     = d.isRefund ? 16 : 1;
        
        Map<String,Object> invoiceDraft = new Map<String,Object>{
            'date'         => isoDate,
            'currency'     => 'EUR',
            'vatIncluded'  => true,
            'customer'     => new Map<String,Object>{
                'customerNumber' => d.revisoCustomerNo
            },
            'paymentTerms' => new Map<String,Object>{
                'paymentTermsNumber' => 5
            },
            'paymentType'  => new Map<String,Object>{
                'paymentTypeNumber' => mapPaymentMethod(d.paymentMethod)
            },
            'bankAccount'  => new Map<String,Object>{
                'accountNumber' => resolveBankAccount(d)
            },
            'numberSeries' => new Map<String,Object>{
                'numberSeriesNumber' => numberSeries
            },
            'lines' => new List<Object>{
                new Map<String,Object>{
                    'description'              => mapClaseServicioToProductName(d.claseServicio, d.tipoServicio),
                    'lineNumber'               => 1,
                    'product'                  => new Map<String,Object>{
                        'productNumber' => mapClaseServicioToProductNumber(d.claseServicio)
                    },
                    'quantity'                 => 1,
                    'unitNetPrice'             => amountWithoutVAT,
                    'manuallyEditedSalesPrice' => true,
                    'totalNetAmount'           => amountWithoutVAT,
                    'totalVatAmount'           => vatAmount,
                    'totalGrossAmount'         => grossAmount,
                    'vatInfo'                  => new Map<String,Object>{
                        'vatAccount' => new Map<String,Object>{
                            'vatCode' => d.vatPercent 
                        },
                        'vatRate' => vatRate
                    }
                }
            },
            'vatCodeGroups' => new List<Object>{
                new Map<String,Object>{
                    'vatAccount' => new Map<String,Object>{
                        'vatCode' => d.vatPercent // "REP21"
                    },
                    'vatRate'          => vatRate,
                    'totalNetAmount'   => amountWithoutVAT,
                    'totalVatAmount'   => vatAmount,
                    'totalGrossAmount' => grossAmount
                }
            }
        };
        
        return JSON.serialize(invoiceDraft);
    }
    
    
    
    private static String resolveBankAccount(IntegrationRevisoController.PaymentDTO d) {
        if (d != null && String.isNotBlank(d.bankAccount)) {
            return d.bankAccount;
        }

        return DEFAULT_BANK_ACCOUNT;
    }
    
    public static String bookDraftInvoice(String id) {
        return JSON.serialize(new Map<String,Object>{
            'id'                  => id
        });
    }
    
    public static String buildMatchBody(IntegrationRevisoController.PaymentDTO d) {
        Decimal amountPaid = resolveSignedAmount(d);

        return JSON.serialize(new Map<String,Object>{
            'date' => formatDateToString(d.invoiceDate),
            'currency' => d.currencyCode,
            'numberSeries' => new Map<String,Object>{ 'numberSeriesNumber' => 2 },
            'exchangeRate' => 1.0,
            
            'lines' => buildPaymentLines(d, amountPaid)
        });
    }
    
    
    private static List<Object> buildPaymentLines(IntegrationRevisoController.PaymentDTO d, Decimal amountPaid) {
        List<Object> lines = new List<Object>();
        Integer sign = (d != null && d.isRefund) ? 1 : -1;
        
        // 1) Banco (entrada del cobro)
        lines.add(new Map<String,Object>{
            'contraAccount' => new Map<String,Object>{
                'accountNumber' => resolveBankAccount(d)
            },
            'amount' => amountPaid,
            'text'   => 'Cobro factura ' + d.displayInvoiceNumber
        });
        
        lines.add(new Map<String,Object>{
            'customer'         => new Map<String,Object>{ 'customerNumber' => d.revisoCustomerNo },
            'invoiceReference' => String.valueOf(d.revisoPaymentDocId),
            'amount'           => amountPaid,
            'text'             => 'Aplicación cliente ' + d.displayInvoiceNumber
        });
        
        
        if (!d.isRefund && d != null && d.stripeFee != null && d.stripeFee.abs() > 0) {
            Decimal fee = d.stripeFee.abs().setScale(2, RoundingMode.HALF_UP);
            Decimal signedFee = fee * sign;
            
            lines.add(new Map<String,Object>{
                'contraAccount' => new Map<String,Object>{
                    'accountNumber' => STRIPE_FEES_ACCOUNT
                },
                'amount' => signedFee,
                'text'   => 'Comisión Stripe ' + (d.displayInvoiceNumber != null ? d.displayInvoiceNumber : '')
            });
            
            lines.add(new Map<String,Object>{
                'contraAccount' => new Map<String,Object>{
                    'accountNumber' => resolveBankAccount(d)
                },
                'amount' => signedFee * -1,
                'text'   => 'Ajuste comisión Stripe ' + (d.displayInvoiceNumber != null ? d.displayInvoiceNumber : '')
            });
        }
        
        if (d.isRefund && d != null && d.stripeDisputeFee != null && d.stripeDisputeFee.abs() > 0) {
            Decimal disputeFee = d.stripeDisputeFee.abs().setScale(2, RoundingMode.HALF_UP);
            lines.add(new Map<String,Object>{
                'contraAccount' => new Map<String,Object>{
                    'accountNumber' => STRIPE_FEES_ACCOUNT
                },
                'amount' => disputeFee * -1,
                'text'   => 'Comisión disputa Stripe ' + (d.displayInvoiceNumber != null ? d.displayInvoiceNumber : '')
            });
            lines.add(new Map<String,Object>{
                'contraAccount' => new Map<String,Object>{
                    'accountNumber' => resolveBankAccount(d)
                },
                'amount' => disputeFee,
                'text'   => 'Ajuste disputa Stripe ' + (d.displayInvoiceNumber != null ? d.displayInvoiceNumber : '')
            });
        }
        
        return lines;
    }
    
    public static IntegrationResponse parsePaymentDraft(HttpResponse res, IntegrationRevisoController.PaymentDTO d) {
        if(res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            Map<String,Object> responseBody = (Map<String,Object>)JSON.deserializeUntyped(res.getBody());
            
            if(responseBody != null && responseBody.containsKey('voucherId')) {
                d.revisoVoucherId = String.valueOf(responseBody.get('voucherId'));
                return new IntegrationResponse(true, 'Borrador cobro ' + d.revisoVoucherId, null);
            }
        }
        return new IntegrationResponse(false, res.getBody(), 'HTTP_' + res.getStatusCode());
    }
    
    public static String bookDraftPayment(IntegrationRevisoController.PaymentDTO d, String draftVoucherId) {
        System.debug('Booking payment with voucherId: ' + draftVoucherId);
        List<Map<String, Object>> bookedBody = new List<Map<String, Object>>{
            new Map<String, Object>{
                'voucherId' => draftVoucherId,
                'date'      => formatDateToString(d.invoiceDate)
            }
        };
        return JSON.serialize(bookedBody);
    }
    
    public static IntegrationResponse parseCustomer(HttpResponse res, IntegrationRevisoController.PaymentDTO d) {
        if(res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            Map<String,Object> responseBody = (Map<String,Object>)JSON.deserializeUntyped(res.getBody());
            
            if(responseBody != null && responseBody.containsKey('customerNumber')) {
                d.revisoCustomerNo = Long.valueOf(String.valueOf(responseBody.get('customerNumber')));
                return new IntegrationResponse(true, 'Cliente ' + d.revisoCustomerNo, null);
            }
        }
        return new IntegrationResponse(false, res.getBody(), 'HTTP_' + res.getStatusCode());
    }
    
    public static IntegrationResponse parseInvoiceDraft(HttpResponse res, IntegrationRevisoController.PaymentDTO d) {
        if(res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            Map<String,Object> responseBody = (Map<String,Object>)JSON.deserializeUntyped(res.getBody());
            
            if(responseBody != null && responseBody.containsKey('id')) {
                d.revisoVoucherId = String.valueOf(responseBody.get('id'));
                return new IntegrationResponse(true, 'Borrador factura ' + d.revisoVoucherId, null);
            }
        }
        return new IntegrationResponse(false, res.getBody(), 'HTTP_' + res.getStatusCode());
    }
    
    public static IntegrationResponse parseInvoiceBook(HttpResponse res, IntegrationRevisoController.PaymentDTO d) {
        if(res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            Map<String,Object> responseBody = (Map<String,Object>)JSON.deserializeUntyped(res.getBody());
            
            if(responseBody != null && responseBody.containsKey('bookedInvoiceNumber')) {
                d.revisoPaymentDocId = Long.valueOf(String.valueOf(responseBody.get('bookedInvoiceNumber')));
                d.displayInvoiceNumber = String.valueOf(responseBody.get('displayInvoiceNumber'));
                return new IntegrationResponse(true, 'Factura publicada ' + d.revisoPaymentDocId, null);
            }
        }
        return new IntegrationResponse(false, res.getBody(), 'HTTP_' + res.getStatusCode());
    }
    
    public static IntegrationResponse parseMatch(HttpResponse res, IntegrationRevisoController.PaymentDTO d) {
        if(res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            try {
                // Attempt to parse the response body as a List
                List<Object> responseList = (List<Object>)JSON.deserializeUntyped(res.getBody());
                // Optionally, inspect the list to confirm success criteria if needed
                System.debug('Parsed booked payment response as List: ' + responseList);
                return new IntegrationResponse(true, 'Cobro aplicado correctamente', null);
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'Failed to parse booked payment response as List: ' + e.getMessage());
                // If parsing fails, still return success based on status code, but log the warning
                return new IntegrationResponse(true, 'Cobro aplicado (parsing warning)', e.getMessage());
            }
        } else {
            // Handle non-success status codes
            return new IntegrationResponse(false, res.getBody(), 'HTTP_' + res.getStatusCode());
        }
    }
    
    
    private static Integer mapPaymentMethod(String method) {
        switch on method?.toLowerCase() {
            when '01' { return 16; }
            when 'Tarjeta de Crédito' { return 62; }
            when 'Metálico' { return 61; }
            when else { return 2; }
        }
    }
    
    private static String formatDateToString(Date dt) {
        if (dt == null) return null;
        DateTime dtTime = DateTime.newInstance(dt.year(), dt.month(), dt.day());
        return dtTime.format('yyyy-MM-dd');
    }
    
    private static Decimal resolveSignedAmount(IntegrationRevisoController.PaymentDTO d) {
        if (d == null || d.amount == null) return 0;
        Decimal baseAmount = d.amount.abs();
        Integer sign = d.isRefund ? 1 : -1;
        return baseAmount * sign;
    }
    
    
    private static String mapClaseServicioToProductNumber(String claseServicio) {
        if (claseServicio == null) return '1';
        
        switch on claseServicio.toLowerCase() {
            when 'ip' { return '1'; }
            when 'despido' { return '7'; }
            when 'discapacidad' { return '8'; }
            when 'cp' { return '8'; }
            when 'estudio', 'cálculo', 'presentación', 'upgrade cálculo e', 'upgrade presetación c', 'upgrade presetación e' { return '9'; }
            when 'compatibilidad' { return '8'; }
            when 'revisión' { return '1'; }
            when 'premium' { return '8'; }
            when 'it' { return '8'; }
            when 'seguro de vida' { return '8'; }
            when 'reclamación laboral' { return '7'; }
            when 'otros' { return '8'; }
            when 'complemento paternidad' { return '8'; }
            when else { return '1'; }
        }
    }
    
    // Method to map Clase_Servicio__c to Reviso product name
    private static String mapClaseServicioToProductName(String claseServicio, String tipoServicio) {
        if (claseServicio == null) return 'Producto Desconocido';
        
        switch on claseServicio.toLowerCase() {
            when 'ip' { return mapIpProductName(tipoServicio); }
            when 'despido' { return 'LABORAL'; }
            when 'discapacidad' { return 'RESTO SERVICIOS'; }
            when 'cp' { return 'RESTO SERVICIOS'; }
            /*when 'estudio' { return 'JUBILACION?'; }
            when 'cálculo' { return 'JUBILACION?'; }
            when 'presentación' { return 'JUBILACION?'; }
            when 'upgrade cálculo e' { return 'JUBILACION?'; }
            when 'upgrade presetación c' { return 'JUBILACION?'; }
            when 'upgrade presetación e' { return 'JUBILACION?'; }*/
            when 'compatibilidad' { return 'RESTO SERVICIOS'; }
            when 'revisión' { return 'HONORARIOS INICIALES IP'; }
            when 'premium' { return 'RESTO SERVICIOS'; }
            when 'it' { return 'RESTO DE SERVICIOS'; }
            when 'seguro de vida' { return 'RESTO DE SERVICIOS'; }
            when 'reclamación laboral' { return 'LABORAL'; }
            when 'otros' { return 'RESTO DE SERVICIOS'; }
            when 'complemento paternidad' { return 'RESTO DE SERVICIOS'; }
            when else { return 'Producto Desconocido'; }
        }
    }

    private static String mapIpProductName(String tipoServicio) {
        String tipo = tipoServicio != null ? tipoServicio.trim() : null;
        if (tipo == '02') {
            return 'HONORARIOS FINALES IP';
        }
        return 'HONORARIOS INICIALES IP';
    }
}