use std::collections::HashMap;

use indexmap::IndexMap;

use crate::asm::{
    param::Parameters,
    parser::{Function, Inline, Value},
    symbols::SymbolTable,
};

#[derive(Clone, Debug, PartialEq)]
pub enum EvalType {
    Final,
    Sizing,
}

impl EvalType {
    pub fn if_not_sizing(&self, new_type: EvalType) -> EvalType {
        match self {
            EvalType::Sizing => EvalType::Sizing,
            _ => new_type,
        }
    }
}

#[derive(Clone)]
pub struct EvalFields<'src> {
    pub parameters: &'src Parameters,
    pub table: &'src SymbolTable<'src>,
    pub const_variables: &'src HashMap<&'src str, Value>,
    pub context: EvalType,
    pub inline_functions: &'src IndexMap<&'src str, Inline<'src>>,
    pub functions: &'src HashMap<&'src str, Function<'src>>,
}
