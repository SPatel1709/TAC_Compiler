#ifndef BACKPATCH_H
#define BACKPATCH_H

#include "list.h"
#include "codegen.h"

#define MAXCODES 10000

typedef struct{
    int jumpto;
    InstructionKind_t cat;
    char* instruction;
} Instruction_t;

// global instructions
extern Instruction_t instruction[MAXCODES];
extern int nextInstruction;

// list operations
List_t* make_list(int instrIndex);
List_t* merge(List_t* list1, List_t* list2);

// backpatching operation
void back_patch(List_t* list, int jumpto);

// print instructions
void print_instruction();

#endif


/*

make_list() : this is used for the returning the pointer with instrIndex as the value in it
merge()     : to merge to lists in one and return pointer to it
backpatch() : iteratively add jumpto value to all the instructions

*/