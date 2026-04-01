%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <unistd.h>
#include "../include/compiler.h"

typedef struct TypePair_s {
    int typeID;      
    int tableID;     
    char *id;
} TypePair_t;

extern int yylineno;
extern FILE *yyin;
extern int yylex();

void yyerror(const char *msg) { 
    fprintf(stderr, "*** Error: %s at line no: %d\n", msg, yylineno); 
    exit(1); 
}

char* my_strdup(const char *str) {
    if (!str) return NULL;
    size_t len = strlen(str) + 1;
    char *dest = (char*)malloc(len);
    return dest ? (char*)memcpy(dest, str, len) : NULL;
}

/*
Codegen.c functions used:
Addr_t* create_const_addr(int baseType, int ival, double fval, int constType);   
    creates Addr_t for INTCONST or FLTCONST

Addr_t* new_temp_var(int baseType);
    creates a new temporary variable of given baseType

Addr_t* create_offset_addr(int baseType, int offset, int tableId, int dttype);
    creates Addr_t for with absolte offset in symbol table

Addr_t* gen_binary_op(Addr_t* left, Addr_t* right, const char* op);
    creates temp Addr_t for result of binary operation between left and right

Addr_t* gen_array_index(Addr_t* arrayAddr, Addr_t* indexAddr, int elemSize, int baseOffset, int tableId, int elemType);

int widen_type(Addr_t* addr, int newType);
    widens addr to newType if possible, returns 1 if successful else 0

Addr_t* cast_type(Addr_t* addr, int newType);
    casts addr to newType if possible, returns new Addr_t

char* print_term(Addr_t* addr);
    returns the representation of addr as a string



symbol_table.c functions used:
int insert_symbol(const char* id, int typeID, int tableID);
int lookup_symbol(const char* id, int tableID);
void print_all_symbol_tables();

type_table.c functions used:
int register_struct_type(const char* structName, int tableID);
int register_array_type(int elemTypeID, int length);
int lookup_type(const char* typeName);
void print_types();
*/

%}

%union {
    int ival;              
    double fval;           
    char* sval;            
    struct TypePair_s *tpair; 
    struct Addr_s *addr;
    struct Bool_s *boolist;
    struct NextList_s *nextlist;
         
}

%token LNG INT FLT DBL STRUCT WHILE IF ELSE LOG_AND LOG_OR LOG_NOT

%token <ival> NUM
%token <fval> FLTCNST
%token <sval> ID RELOP

%type <ival> BASIC DIM M_StructReg M_CheckType M_CONDITIONAL 
%type <addr> EXPR TERM FACTOR ITEM SMPLITEM AREF TERM2
%type <tpair> VAR M_TypeCap M_TypeFwd M_ArrElem M_StructFin M_StructRes VARLIST M_NewItem M_StructTbl
%type <ival> PROG DECLIST DECL M_Global M_PrevTbl M_NewTbl
%type <boolist> BOOL BOOL_AND BOOL_TERM
%type <nextlist> STMT N_CONDITIONAL STMTLIST

%start PROG

%%

PROG : M_Global DECLIST 
     {
         print_types();
         print_all_symbol_tables();
     } STMTLIST
     {
         // Backpatch any remaining gotos to end of program
         if($4 && $4->nextList) {
             back_patch($4->nextList, nextInstruction);
         }
         print_instruction();
     }
     ;

M_Global :{ $$ = 0; }
         ;

DECLIST : DECLIST M_PrevTbl DECL
        | DECL
        ;

M_PrevTbl :{ $$ = $<ival>-1; }
          ;

DECL : BASIC M_TypeCap VARLIST ';'                                            { free($2); $$ = 0; }
     | STRUCT ID M_StructReg '{' M_NewTbl DECLIST '}' M_StructFin ';'         { free($2); free($8); $$ = 0;}
     | STRUCT ID M_StructReg '{' M_NewTbl DECLIST '}' M_StructFin VARLIST ';' { free($2); free($8); $$ = 0;}
     | STRUCT ID M_StructRes VARLIST ';'                                      { free($2); free($3); $$ = 0;}
     ;

M_NewTbl :{
             $$ = nextSymbolTableId++;
         }
         ;

M_StructReg :{
                char *temp = malloc(strlen($<sval>0) + 64);
                sprintf(temp, "struct %s with symbol table %d", $<sval>0, nextSymbolTableId);
                $$ = register_struct_type(temp, nextSymbolTableId);
                free(temp);
            }
            ;

M_StructFin :{
                $$ = malloc(sizeof(TypePair_t));
                $$->typeID = $<ival>-4;
                $$->tableID = $<ival>-7;
                $$->id = NULL;
                typeRegistry[$$->typeID].byteSize = symbolTableWidth[$<ival>-2];
            }
            ;

M_StructRes :{
                $$ = malloc(sizeof(TypePair_t));
                int typeId = lookup_type($<sval>0);
                if (typeId < 0) {
                    char errMsg[256];
                    sprintf(errMsg, "Unknown struct '%s'", $<sval>0);
                    yyerror(errMsg);
                }
                $$->typeID = typeId;
                $$->tableID = $<ival>-2;
                $$->id = NULL;
            }
            ;

BASIC : INT { $$ = 0; }
      | FLT { $$ = 1; }
      | LNG { $$ = 2; }
      | DBL { $$ = 3; }
      ;

M_TypeCap :{
              $$ = malloc(sizeof(TypePair_t));
              $$->typeID = $<ival>0;
              $$->tableID = $<ival>-1;
              $$->id = NULL;
          }
          ;

VARLIST : VARLIST ',' M_TypeFwd VAR
        {
            insert_symbol($4->id, $4->typeID, $3->tableID);
            free($4->id); free($4); free($3);
        }
        | VAR
        {
            insert_symbol($1->id, $1->typeID, ($<tpair>0)->tableID);
            free($1->id);
            $$ = malloc(sizeof(TypePair_t));
            $$->typeID = ($<tpair>0)->typeID;
            $$->tableID = ($<tpair>0)->tableID;
            $$->id = NULL;
            free($1);
        }
        ;

M_TypeFwd :{
              $$ = malloc(sizeof(TypePair_t));
              $$->typeID = ($<tpair>-1)->typeID;
              $$->tableID = ($<tpair>-1)->tableID;
              $$->id = NULL;
          }
          ;

VAR : ID M_TypeFwd DIM
    {
        $$ = malloc(sizeof(TypePair_t));
        $$->id = my_strdup($1);
        $$->typeID = $3;
        $$->tableID = 0;
        free($2); free($1);
    }
    ;

DIM : '[' NUM ']' M_ArrElem DIM { $$ = register_array_type($5, $2); free($4); }
    |                           {  $$ = ($<tpair>0)->typeID;  }
    ;

M_ArrElem :{  $$ = malloc(sizeof(TypePair_t));
              $$->typeID = ($<tpair>-3)->typeID;
              $$->id = NULL;
              $$->tableID = 0;
           }
          ;

STMTLIST : STMTLIST M_CONDITIONAL STMT
         {
             $$ = malloc(sizeof(NextList_t));
             back_patch($1->nextList,$2);
             $$->nextList=$3->nextList;
         }
         | 
         {
             $$ = malloc(sizeof(NextList_t));
             $$->nextList = NULL;
         }
         ;

STMT : ASGN { $$ = malloc(sizeof(NextList_t)); $$->nextList = NULL; }
     | IF '(' BOOL ')' M_CONDITIONAL '{' STMTLIST '}' 
                            {   
                                $$ = malloc(sizeof(NextList_t));
                                back_patch($3->trueList,$5);
                                $$->nextList = merge($3->falseList,$7->nextList);
                            }

     | IF '(' BOOL ')' M_CONDITIONAL '{' STMTLIST '}' N_CONDITIONAL ELSE M_CONDITIONAL '{' STMTLIST '}' 
                            {   
                                $$ = malloc(sizeof(NextList_t));
                                back_patch($3->trueList,$5);
                                back_patch($3->falseList,$11);
                                struct List_s* temp = merge($7->nextList,$9->nextList);
                                $$->nextList=merge(temp,$13->nextList);
                            }
     | WHILE M_CONDITIONAL '(' BOOL ')' M_CONDITIONAL '{' STMTLIST '}'
                            {
                                $$ = malloc(sizeof(NextList_t));
                                back_patch($8->nextList,$2);
                                back_patch($4->trueList,$6);
                                $$->nextList=$4->falseList;
                                gen("goto",GOTO, $2);
                            }       
     ;

N_CONDITIONAL : { 
                  $$ = malloc(sizeof(NextList_t));
                  $$->nextList=make_list(nextInstruction);
                  gen("goto",GOTO, -1);
                }

ASGN : M_NewItem ITEM M_CheckType '=' EXPR ';'
     {
         Addr_t* right = cast_type($5, $2->dttype);
         
         // Generate: MEM(item, size) = right
         char buf[256];
         char* itemStr = print_term($2);
         char* rightStr = print_term(right);
         snprintf(buf, sizeof(buf), "[%s] MEM(%s,%d) = %s", get_type($2->dttype), itemStr, 
                typeRegistry[$2->dttype].byteSize, rightStr);
         gen(buf,ASSIGNMENT, -1);
         free(itemStr);
         free(rightStr);
         
         free(right); free($2); free($5); free($1);
     }
     ;

M_CheckType :{
              $$ = $<addr>0->dttype;  // dttype now stores the actual data type
              if($$ > 3) {
                  yyerror("invalid type of l-value");
              }
            }
            ;

EXPR : EXPR '+' TERM   { $$ = gen_binary_op($1, $3, "+"); } // generates a new temporary and also generates other temporaries if type conversion is needed
     | EXPR '-' TERM   { $$ = gen_binary_op($1, $3, "-"); }
     | TERM            { $$ = $1; }
     ;

TERM : TERM '*' TERM2 { $$ = gen_binary_op($1, $3, "*"); }
     | TERM '/' TERM2 { $$ = gen_binary_op($1, $3, "/"); }
     | TERM '%' TERM2 { $$ = gen_binary_op($1, $3, "%%");}
     | TERM2          { $$ = $1; }
     ;

TERM2 : FACTOR {  
                 if($$->addrtype!=INTCONST && $$->addrtype!=FLTCONST){
                    $$ = new_temp_var($$->dttype);
                    char buf[256];
                    char* tempStr = print_term($$);
                    char* factorStr = print_term($1);
                    snprintf(buf, sizeof(buf), "[%s] %s = MEM(%s,%d)", get_type($$->dttype), tempStr, factorStr,
                            typeRegistry[$$->dttype].byteSize);
                    gen(buf, ASSIGNMENT, -1);
                    free(tempStr);
                    free(factorStr);
                    free($1);
                 }
                 else { $$ = $1; }
                    }
      | '-' FACTOR {   
                     if($2->addrtype==INTCONST){ 
                        $2->value.ival = -($2->value.ival); 
                        $$ = $2;
                     }
                     else if($2->addrtype==FLTCONST){ 
                        $2->value.fval = -($2->value.fval); 
                        $$ = $2;
                     }
                     else{
                        $$ = new_temp_var($2->dttype);

                        char buf[256];
                        char* tempStr = print_term($$);
                        char* factorStr = print_term($2);
                        snprintf(buf, sizeof(buf), "[%s] %s = - %s", get_type($$->dttype), tempStr, factorStr);
                        gen(buf, ASSIGNMENT, -1);
                        free(tempStr);
                        free(factorStr);
                        free($2);
                     }
                  }
      ; 


FACTOR : NUM                        { $$ = create_const_addr(0, $1, 0, INTCONST); }
       | FLTCNST                    { $$ = create_const_addr(3, 0, $1, FLTCONST);}
       | M_NewItem ITEM M_CheckType   { $$=$2; }
                                    //{
                                    //   $$ = new_temp_var($2->dttype);
                                    //
                                    //   char buf[256];
                                    //   char* tempStr = print_term($$);
                                    //   char* itemStr = print_term($2);
                                    //   snprintf(buf, sizeof(buf), "[%s] %s = MEM(%s,%d)", get_type($$->dttype), tempStr,
                                    //           itemStr, typeRegistry[$$->dttype].byteSize);
                                    //   gen(buf, ASSIGNMENT, -1);
                                    //   free(tempStr);
                                    //   free(itemStr);
                                      
                                    //   free($2); free($1);
                                    //}
       | '(' EXPR ')'               { $$ = $2; }
       /* | '-' FACTOR                 {   
                                        if($2->addrtype==INTCONST){ $2->value.ival = -($2->value.ival); $$ = $2; }
                                        else if($2->addrtype==FLTCONST){ $2->value.fval = -($2->value.fval); $$ = $2; }
                                        else if($2->addrtype==TEMP){
                                        $$ = new_temp_var($2->dttype);  // Use dttype from the factor

                                        char buf[256];
                                        char* tempStr = print_term($$);
                                        char* factorStr = print_term($2);
                                        snprintf(buf, sizeof(buf), "[%s] %s = - %s", get_type($$->dttype), tempStr, factorStr);
                                        gen(buf, ASSIGNMENT, -1);
                                        free(tempStr);
                                        free(factorStr);
                                        
                                        free($2);
                                        }


       } */
       ;

M_NewItem :{
              $$ = malloc(sizeof(TypePair_t));
              $$->typeID = 0;
              $$->tableID = 0;
              $$->id = NULL;
           }
           ;

ITEM : SMPLITEM                         { $$ = $1; }
     | ITEM '.' M_StructTbl SMPLITEM
     {

         $$ = create_toffset_addr($4->dttype, tempVarCnt++);
         $$->tableId = $4->tableId;
         
         char buf[256];
         char* tempStr = print_term($$);
         char* itemStr = print_term($1);
         char* smplStr = print_term($4);
         snprintf(buf, sizeof(buf), "[%s] %s = %s + %s", get_type(0), tempStr, itemStr, smplStr);
         gen(buf, ASSIGNMENT, -1);
         free(tempStr);
         free(itemStr);
         free(smplStr);
         
         free($1); free($3); free($4);
     }
     ;

M_StructTbl :{
                $$ = malloc(sizeof(TypePair_t));
                int itemType = $<addr>-1->dttype;  // Use dttype instead of baseType
                $$->tableID = typeRegistry[itemType].baseIndex;
                $$->typeID = -1;
                $$->id = NULL;
            }
            ;

SMPLITEM : ID   {
                    int tableIdx = $<tpair>0->tableID;
                    int symIdx = lookup_symbol($1, tableIdx);
                    int type = symbolRegistry[tableIdx][symIdx].typeIdx;
                    int offset = symbolRegistry[tableIdx][symIdx].offset;
                    $$ = create_offset_addr(type, offset, tableIdx);
                    free($1);
                }
         | AREF { $$ = $1; }
         ;

AREF : AREF '[' EXPR ']' {
                            int elemType = typeRegistry[$1->dttype].baseIndex;
                            int elemSize = typeRegistry[elemType].byteSize;  
                            $$ = gen_array_index($1, $3, elemSize, 0, $1->tableId, elemType);
                         }
     | ID '[' EXPR ']'   {
                            int tableIdx = $<tpair>0->tableID;
                            int symIdx = lookup_symbol($1, tableIdx);
                            int arrayType = symbolRegistry[tableIdx][symIdx].typeIdx;
                            int elemType = typeRegistry[arrayType].baseIndex;
                            int elemSize = typeRegistry[elemType].byteSize;
                            int offset = symbolRegistry[tableIdx][symIdx].offset;
                            $$ = gen_array_index(NULL, $3, elemSize, offset, tableIdx, elemType);
                            free($1);
                        }
     ;


BOOL : BOOL LOG_OR M_CONDITIONAL BOOL_AND   { 
                                          $$ = malloc(sizeof(Bool_t));
                                          back_patch($1->falseList,$3);
                                          $$->trueList=merge($1->trueList,$4->trueList);
                                          $$->falseList=$4->falseList;
                                         }
     | BOOL_AND
                                        {
                                          $$ = $1;
                                        }
     ;

BOOL_AND : BOOL_AND LOG_AND M_CONDITIONAL BOOL_TERM  { 
                                           $$ = malloc(sizeof(Bool_t));
                                           back_patch($1->trueList,$3);
                                           $$->trueList=$4->trueList;
                                           $$->falseList=merge($1->falseList,$4->falseList);
                                        }
         | BOOL_TERM
                                        {
                                          $$ = $1;
                                        }
         ;

BOOL_TERM : LOG_NOT BOOL_TERM          { 
                                          $$ = malloc(sizeof(Bool_t));
                                          $$->trueList=$2->falseList;
                                          $$->falseList=$2->trueList;
                                        }
          | '(' BOOL ')'               {  
                                          $$ = malloc(sizeof(Bool_t));
                                          $$->trueList=$2->trueList;
                                          $$->falseList=$2->falseList;
                                        }
          | EXPR RELOP EXPR            { 
                                          $$ = malloc(sizeof(Bool_t));

                                          int tp = widen_type($1, $3);
                                          Addr_t* castLeft = cast_type($1, tp);
                                          Addr_t* castRight = cast_type($3, tp);

                                          $$->trueList = make_list(nextInstruction);
                                          gen_conditional_jump(castLeft, $2, castRight);

                                          $$->falseList = make_list(nextInstruction);
                                          gen("goto", GOTO, -1);

                                          free($1); free($3); free($2);
                                          free(castLeft); free(castRight);
                                        }
          ;

M_CONDITIONAL :  { $$=nextInstruction; }


%%