#include "codegen.h"
#include "type_table.h"
#include "backpatch.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>


// see codegen.h for the exact uses of the function


int tempVarCnt = 1;

extern char* my_strdup(const char *str);

char* get_type(int type)
{
    if(type==0) return "int";
    else if (type==1) return "flt";
    else if (type==2) return "lng";
    else if(type==3) return "dbl";
    else {
        fprintf(stderr,"Unknown type %d\n",type);
        exit(1);
    }
}

Addr_t* create_const_addr(int dttype, int ival, double fval, AddrType_t addrtype) {
    Addr_t* addr = malloc(sizeof(Addr_t));
    addr->dttype = dttype;
    addr->addrtype = addrtype;
    

    if (addrtype == INTCONST) {
        addr->value.ival = ival;
    } else if (addrtype == FLTCONST) {
        addr->value.fval = fval;
    }
    
    return addr;
}

Addr_t* create_offset_addr(int dttype, int offset, int tableId) {
    Addr_t* addr = malloc(sizeof(Addr_t));
    addr->dttype = dttype;
    addr->addrtype = OFFSET;
    addr->value.offset = offset;
    addr->tableId = tableId;
    return addr;
}

Addr_t* create_toffset_addr(int dttype, int toffset)
{
    Addr_t* addr = malloc(sizeof(Addr_t));
    addr->dttype = dttype;          
    addr->addrtype = TOFFSET;      
    addr->value.toffset = toffset;
    return addr;
}

// making a temp type variable
Addr_t* new_temp_var(int datatype)
{
    Addr_t* temp = (Addr_t*)malloc(sizeof(Addr_t));
    temp->dttype=datatype;
    temp->addrtype=TEMP;
    temp->value.tempval=tempVarCnt++;
    return temp;
}

Addr_t* gen_binary_op(Addr_t* left, Addr_t* right, const char* op) {
    int tp = widen_type(left, right);
    Addr_t* castLeft = cast_type(left, tp);
    Addr_t* castRight = cast_type(right, tp);
    Addr_t* result = new_temp_var(tp);
    
    // evaulating expressions here.
    char buf[256];
    char* resultStr = print_term(result);
    char* leftStr = print_term(castLeft);
    char* rightStr = print_term(castRight);
    snprintf(buf, sizeof(buf), "[%s] %s = %s %s %s", get_type(result->dttype), resultStr, leftStr, op, rightStr);
    gen(buf,ASSIGNMENT, -1);
    free(resultStr);
    free(leftStr);
    free(rightStr);
    
    free(castLeft);
    free(castRight);
    free(left);
    free(right);
    
    return result;
}

Addr_t* gen_array_index(Addr_t* base, Addr_t* index, int elemSize, 
                             int baseOffset, int tableId, int elemType) {
    Addr_t* expr = cast_type(index, 0);
    Addr_t* temp = new_temp_var(0);
    
    Addr_t* result = create_toffset_addr(elemType, tempVarCnt++);
    result->tableId = base ? base->tableId : tableId;
    
    char buf[256];
    char* tempStr = print_term(temp);
    char* exprStr = print_term(expr);
    snprintf(buf, sizeof(buf), "[%s] %s = %d * %s", get_type(0), tempStr, elemSize, exprStr);
    gen(buf, ASSIGNMENT, -1);
    free(exprStr);
    
    char* resultStr = print_term(result);
    if (base) {
        char* baseStr = print_term(base);
        snprintf(buf, sizeof(buf), "[%s] %s = %s + %s", get_type(0), resultStr, baseStr, tempStr);
        gen(buf, ASSIGNMENT, -1);
        free(baseStr);
    } else {
        snprintf(buf, sizeof(buf), "[%s] %s = %d + %s", get_type(0), resultStr, baseOffset, tempStr);
        gen(buf, ASSIGNMENT, -1);
    }
    free(tempStr);
    free(resultStr);
    
    free(temp);
    if (expr != index) free(expr);
    free(index);
    if (base) free(base);
    
    return result;
}

char* print_term(Addr_t* term)
{
    char *s = NULL;
    int len = 0;

    switch (term->addrtype) {
        case TEMP:
            len = snprintf(NULL, 0, "t%d", term->value.tempval);
            s = (char*)malloc(len + 1);
            if (s) snprintf(s, len + 1, "t%d", term->value.tempval);
            break;

        case INTCONST:
            len = snprintf(NULL, 0, "%d", term->value.ival);
            s = (char*)malloc(len + 1);
            if (s) snprintf(s, len + 1, "%d", term->value.ival);
            break;

        case FLTCONST:
            len = snprintf(NULL, 0, "%.16lf", term->value.fval);
            s = (char*)malloc(len + 1);
            if (s) snprintf(s, len + 1, "%.16lf", term->value.fval);
            break;

        case OFFSET:
            len = snprintf(NULL, 0, "%d", term->value.offset);
            s = (char*)malloc(len + 1);
            if (s) snprintf(s, len + 1, "%d", term->value.offset);
            break;

        case TOFFSET:
            // TOFFSET is a temp holding an offset, print it as a temp
            len = snprintf(NULL, 0, "t%d", term->value.toffset);
            s = (char*)malloc(len + 1);
            if (s) snprintf(s, len + 1, "t%d", term->value.toffset);
            break;

        default:
            s = my_strdup("");
            break;
    }

    return s;
}

int widen_type(Addr_t* a, Addr_t* b)
{
    if(a->dttype==1 && b->dttype>a->dttype) return 3;
    else if(b->dttype==1 && a->dttype>b->dttype) return 3;
    else if(a->dttype<b->dttype) return b->dttype;
    else return a->dttype;
}

Addr_t* cast_type(Addr_t* a, int toType)
{
    if(a->dttype==toType) {
        Addr_t* temp = malloc(sizeof(Addr_t));
        temp->dttype = toType;
        temp->addrtype = a->addrtype;
        temp->value = a->value; 
        return temp;
    }
    Addr_t* temp = new_temp_var(toType);
    
    // typecasting wala shit
    char buf[256];
    char* tempStr = print_term(temp);
    char* aStr = print_term(a);
    snprintf(buf, sizeof(buf), "[%s] %s = (%s2%s) %s", get_type(toType), tempStr, get_type(a->dttype), get_type(toType), aStr);
    gen(buf,ASSIGNMENT, -1);
    free(tempStr);
    free(aStr);
    
    return temp;
}

// adding to global instruction array
void gen(const char* instruction_str, InstructionKind_t cat, int jumpto)
{
    instruction[nextInstruction].instruction = my_strdup(instruction_str);
    instruction[nextInstruction].cat = cat;
    instruction[nextInstruction].jumpto = jumpto;
    nextInstruction++;
}

void gen_conditional_jump(Addr_t* left, const char* relop, Addr_t* right)
{
    char buf[256];
    char* leftStr = print_term(left);
    char* rightStr = print_term(right);
    snprintf(buf, sizeof(buf), "if %s %s %s goto ", leftStr, relop, rightStr);
    free(leftStr);
    free(rightStr);
    
    gen(buf, GOTO, -1);
}
