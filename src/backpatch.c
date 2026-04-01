#include "backpatch.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

Instruction_t instruction[MAXCODES];
int nextInstruction = 0;

extern char* my_strdup(const char *str);
extern char* print_term(Addr_t* term);

List_t* make_list(int instrIndex)
{
    List_t* list = malloc(sizeof(List_t));
    list->instrNumber = instrIndex;
    list->nextNode = NULL;
    return list;
}

List_t* merge(List_t* list1, List_t* list2)
{
    if (!list1) return list2;
    if (!list2) return list1;
    
    List_t* temp = list1;
    while(temp->nextNode) {
        temp = temp->nextNode;
    }
    temp->nextNode = list2;
    
    return list1;
}

// backpatching operation
void back_patch(List_t* list, int jumpto)
{
    List_t* temp = list;
    while(temp)
    {
        instruction[temp->instrNumber].jumpto = jumpto;
        temp = temp->nextNode;
    }
}

// print all instructions
void print_instruction()
{
    for(int i = 0; i < nextInstruction; i++)
    {
        printf("%d : ", i);
        
        if(instruction[i].cat == ASSIGNMENT)
            printf("%s\n", instruction[i].instruction);
        else if(instruction[i].cat == GOTO) {
            printf("\t\t%s %d\n", instruction[i].instruction, instruction[i].jumpto);
            printf("\n");
        }
    }
    printf("%d:\n", nextInstruction);
}
