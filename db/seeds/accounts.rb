# db/seeds/accounts.rb

Entity.find_or_create_by!(name: "Denilson") do |entity|
  entity.entity_type = "PF"
  entity.currency = "BRL"
  entity.document = "00000000000" # Placeholder
end

denilson = Entity.find_by!(name: "Denilson")

accounts_tree = {
  "1" => { name: "ATIVO", type: "ASSET", nature: "DEBIT", analytic: false, alias: "ativo", children: {
    "1.1" => { name: "DISPONIVEL", type: "ASSET", nature: "DEBIT", analytic: false, alias: "disponivel", children: {
      "1.1.1" => { name: "CAIXAS", type: "ASSET", nature: "DEBIT", analytic: false, alias: "caixas", children: {
        "1.1.1.1" => { name: "CAIXA", type: "ASSET", nature: "DEBIT", analytic: true, alias: "caixa_geral" },
        "1.1.1.2" => { name: "SICOOB", type: "ASSET", nature: "DEBIT", analytic: true, alias: "sicoob" },
        "1.1.1.3" => { name: "NUBANK", type: "ASSET", nature: "DEBIT", analytic: true, alias: "nubank" }
      }},
      "1.1.2" => { name: "INVESTIMENTOS", type: "ASSET", nature: "DEBIT", analytic: false, alias: "investimentos", children: {
        "1.1.2.1" => { name: "POOL", type: "ASSET", nature: "DEBIT", analytic: true, alias: "pool" },
        "1.1.2.2" => { name: "ROÇA", type: "ASSET", nature: "DEBIT", analytic: true, alias: "roca" },
        "1.1.2.3" => { name: "GERALDO", type: "ASSET", nature: "DEBIT", analytic: false, alias: "", children: {
          "1.1.2.3.1" => { name: "CAMINHONETE", type: "ASSET", nature: "DEBIT", analytic: true, alias: "geraldo_caminhonete" },
          "1.1.2.3.2" => { name: "APARTAMENTO", type: "ASSET", nature: "DEBIT", analytic: true, alias: "geraldo_apartamento" },
          "1.1.2.3.3" => { name: "MARACUJA", type: "ASSET", nature: "DEBIT", analytic: true, alias: "geraldo_maracuja" }
        }},
        "1.1.2.4" => { name: "COINBASE", type: "ASSET", nature: "DEBIT", analytic: true, alias: "coinbase" },
        "1.1.2.5" => { name: "RDC", type: "ASSET", nature: "DEBIT", analytic: true, alias: "rdc" },
        "1.1.2.6" => { name: "EMPRESTIMO CONSORCIO", type: "ASSET", nature: "DEBIT", analytic: true, alias: "emp_consorcio" },
        "1.1.2.7" => { name: "B3", type: "ASSET", nature: "DEBIT", analytic: false, alias: "", children: {
          "1.1.2.3.1" => { name: "RICO VINICIUS", type: "ASSET", nature: "DEBIT", analytic: true, alias: "ricov" },
          "1.1.2.3.2" => { name: "RICO FILLIPE", type: "ASSET", nature: "DEBIT", analytic: true, alias: "ricof" },
          "1.1.2.3.3" => { name: "TVRI 11", type: "ASSET", nature: "DEBIT", analytic: true, alias: "tvri11" }
          
        }},
        
      }}
    }},
    "1.2" => { name: "INDISPONIVEL", type: "ASSET", nature: "DEBIT", analytic: false, alias: "indisponivel", children: {
      "1.2.2" => { name: "ELETROELETRONICOS", type: "ASSET", nature: "DEBIT", analytic: true, alias: "eletro-eletronicos" },
      "1.2.3" => { name: "VEICULOS", type: "ASSET", nature: "DEBIT", analytic: false, alias: "veiculos", children: {
        "1.2.3.1" => { name: "HONDA GYZ", type: "ASSET", nature: "DEBIT", analytic: true, alias: "honda_gyz" },
        "1.2.3.2" => { name: "PALIO HBU", type: "ASSET", nature: "DEBIT", analytic: true, alias: "palio_hbu" },
      }}
    }}
  }},
  "2" => { name: "PASSIVO", type: "LIABILITY", nature: "CREDIT", analytic: false, alias: "passivo", children: {
    "2.1" => { name: "CIRCULANTE", type: "LIABILITY", nature: "CREDIT", analytic: false, alias: "passivo_circulante", children: {
      "2.1.1" => { name: "CARTOES", type: "LIABILITY", nature: "CREDIT", analytic: false, alias: "cartoes", children: {
        "2.1.1.1" => { name: "CARTAO SICOOB", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "sicoob_cartao" },
        "2.1.1.2" => { name: "CARTAO NUBANK", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "nubank_cartao" }
      }}
    }},
    "2.2" => { name: "TRANSFERENCIAS", type: "LIABILITY", nature: "CREDIT", analytic: false, alias: "familiares", children: {
      "2.2.1" => { name: "FILLIPE PEREIRA PALHARES", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "fillipe_transferencia" },
      "2.2.2" => { name: "VINICIUS", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "vinicius_transferencia" },
      "2.2.3" => { name: "ANTONIO PEDRO BATISTA", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "antonio_pedro_transferencia" },
      "2.2.4" => { name: "GERALDO MARIANO", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "geraldo_transferencia" },
      "2.2.5" => { name: "HUBS DE PAGAMENTO", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "hubs_pagamentos_transferencia" }

    }},
    "2.3" => { name: "CONTAS A PAGAR", type: "LIABILITY", nature: "CREDIT", analytic: false, alias: "familiares", children: {
      "2.3.1" => { name: "PAGAMENTOS ", type: "LIABILITY", nature: "CREDIT", analytic: true, alias: "pagamentos_pendentes" },
    }}
  }},
  "3" => { name: "RECEITAS", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "receitas", children: {
    "3.1" => { name: "SALARIOS", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "salarios", children: {
      "3.1.1" => { name: "JOSE MARIA", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "jose_maria", children: {
        "3.1.1.1" => { name: "LAVRAS", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_lavras" },
        "3.1.1.4" => { name: "CONFECCOES VIEGAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_alfenas" },
      }},
      "3.1.2" => { name: "GERALDO", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "geraldo", children: {
        "3.1.2.1" => { name: "CONFECCOES PIRES LAGE", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_itauna" },
        "3.1.2.2" => { name: "MALUCAO NOVA SERRANA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_nova_serrana" },
        "3.1.2.3" => { name: "CONFECCOES LUCAS PIRES LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_lafaiete" },
        "3.1.2.4" => { name: "LAURA COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_mariana" },
        "3.1.2.6" => { name: "CARVALHO COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_congonhas" },
        "3.1.2.7" => { name: "IGOR COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_lafaiete2" },
        "3.1.2.8" => { name: "IAGO COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_betim" },
        "3.1.2.9" => { name: "MAGAZINE PARA DE MINAS", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_para_de_minas" },
        "3.1.2.50" => { name: "DIVINOPOLIS", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_divinopolis" },
        
      }},
      "3.1.3" => { name: "EDERSON", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "ederson", children: {
        "3.1.3.10" => { name: "JULIA RODRIGUES COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_ouro_branco" },
        "3.1.3.11" => { name: "JG COMERCIO DE ROUPAS LTDA", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "salario_ouro_branco2" }
      }}
    }},
    "3.2" => { name: "FREE-LANCERS", type: "REVENUE", nature: "CREDIT", analytic: false, alias: "freelancers", children: {
      "3.2.1" => { name: "PROSISCO", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "prosisco" },
      "3.2.2" => { name: "ACSIV", type: "REVENUE", nature: "CREDIT", analytic: true, alias: "acsiv" }
    }}
  }},
  "4" => { name: "DESPESAS", type: "EXPENSE", nature: "DEBIT", analytic: false, alias: "despesas", children: {
    "4.1" => { name: "IMPOSTOS", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "impostos" },
    "4.2" => { name: "ENERGIA ELETRICA", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "energia" },
    "4.3" => { name: "Ingles", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "ingles" },
    "4.4" => { name: "Agua", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "agua" },
    "4.5" => { name: "INTERNET", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "internet" },
    "4.6" => { name: "DENILSON PESSOAL", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "denilson_pessoal" },
    "4.7" => { name: "Unimed", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "unimed" },
    "4.8" => { name: "Carro", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "carro" },
    "4.9" => { name: "CASA", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "casa" },
    "4.10" => { name: "COMPRAS", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "compras" },
    "4.11" => { name: "Celular", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "celular" },
    "4.12" => { name: "Combustivel", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "combustivel" },
    "4.13" => { name: "Sexta Feliz", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "sff" },
    "4.14" => { name: "Netflix", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "netflix" },
    "4.15" => { name: "Banco", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "banco" },
    "4.16" => { name: "Juros", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "juros" },
    "4.18" => { name: "Carne", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "carne" },
    "4.19" => { name: "Pão", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "pao" },
    "4.20" => { name: "Farmácia", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "farmacia" },
    "4.21" => { name: "Katara", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "katara" },    
    "4.22" => { name: "Reserva Geral", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "reserva_geral" },
    "4.23" => { name: "Aikido", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "aikido" },
    "4.24" => { name: "Desconhecido", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "desconhecido" },
    "4.25" => { name: "ACBR", type: "EXPENSE", nature: "DEBIT", analytic: true, alias: "acbr" },

    
    
  }}
}

def create_accounts(entity, tree, parent = nil)
  tree.each do |code, data|
    account = Account.find_by(entity: entity, alias: data[:alias]) || 
              Account.find_by(entity: entity, code: code) || 
              Account.new(entity: entity)
    
    account.assign_attributes(
      entity: entity,
      code: code,
      name: data[:name],
      account_type: data[:type],
      nature: data[:nature],
      is_analytic: data[:analytic],
      alias: data[:alias],
      parent: parent
    )
    
    account.save!
    create_accounts(entity, data[:children], account) if data[:children]
  end
end

puts "Creating accounts tree..."
create_accounts(denilson, accounts_tree)
