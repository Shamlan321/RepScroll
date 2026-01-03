#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#define MAX_EXPENSES 100
#define MAX_CATEGORIES 20
#define MAX_STRING 100

typedef struct {
    int id;
    char category[MAX_STRING];
    float amount;
    char description[MAX_STRING];
    char note[MAX_STRING];
} Expense;

Expense expenses[MAX_EXPENSES];
char categories[MAX_CATEGORIES][MAX_STRING];
float budgets[MAX_CATEGORIES];
int expenseCount = 0;
int categoryCount = 0;
int nextId = 1;

void toLowerCase(char *str) {
    for (int i = 0; str[i]; i++) {
        if (str[i] >= 'A' && str[i] <= 'Z') {
            str[i] = str[i] + 32;
        }
    }
}

void initializeCategories() {
    strcpy(categories[0], "Food");
    strcpy(categories[1], "Transport");
    strcpy(categories[2], "Entertainment");
    strcpy(categories[3], "Bills");
    strcpy(categories[4], "Other");
    
    for (int i = 0; i < 5; i++) {
        budgets[i] = 0.0;
    }
    categoryCount = 5;
}

void loadData() {
    FILE *file = fopen("expenses.dat", "r");
    if (file == NULL) return;
    
    fscanf(file, "%d\n", &categoryCount);
    
    for (int i = 0; i < categoryCount; i++) {
        fgets(categories[i], MAX_STRING, file);
        categories[i][strcspn(categories[i], "\n")] = 0;
        fscanf(file, "%f\n", &budgets[i]);
    }
    
    fscanf(file, "%d\n", &expenseCount);
    
    for (int i = 0; i < expenseCount; i++) {
        fscanf(file, "%d\n", &expenses[i].id);
        fgets(expenses[i].category, MAX_STRING, file);
        expenses[i].category[strcspn(expenses[i].category, "\n")] = 0;
        fscanf(file, "%f\n", &expenses[i].amount);
        fgets(expenses[i].description, MAX_STRING, file);
        expenses[i].description[strcspn(expenses[i].description, "\n")] = 0;
        fgets(expenses[i].note, MAX_STRING, file);
        expenses[i].note[strcspn(expenses[i].note, "\n")] = 0;
        
        if (expenses[i].id >= nextId) {
            nextId = expenses[i].id + 1;
        }
    }
    
    fclose(file);
}

void saveData() {
    FILE *file = fopen("expenses.dat", "w");
    
    fprintf(file, "%d\n", categoryCount);
    for (int i = 0; i < categoryCount; i++) {
        fprintf(file, "%s\n", categories[i]);
        fprintf(file, "%.2f\n", budgets[i]);
    }
    
    fprintf(file, "%d\n", expenseCount);
    for (int i = 0; i < expenseCount; i++) {
        fprintf(file, "%d\n", expenses[i].id);
        fprintf(file, "%s\n", expenses[i].category);
        fprintf(file, "%.2f\n", expenses[i].amount);
        fprintf(file, "%s\n", expenses[i].description);
        fprintf(file, "%s\n", expenses[i].note);
    }
    
    fclose(file);
}

void displayCategories() {
    printf("\nAvailable Categories:\n");
    for (int i = 0; i < categoryCount; i++) {
        printf("%d. %s\n", i + 1, categories[i]);
    }
}

void addCategory() {
    if (categoryCount >= MAX_CATEGORIES) {
        printf("Maximum categories reached!\n");
        return;
    }
    
    printf("\nEnter new category name: ");
    while (getchar() != '\n');
    fgets(categories[categoryCount], MAX_STRING, stdin);
    categories[categoryCount][strcspn(categories[categoryCount], "\n")] = 0;
    
    budgets[categoryCount] = 0.0;
    categoryCount++;
    
    printf("Category added successfully!\n");
}

void checkBudget(char *category) {
    for (int i = 0; i < categoryCount; i++) {
        if (strcmp(categories[i], category) == 0 && budgets[i] > 0) {
            float spent = 0;
            for (int j = 0; j < expenseCount; j++) {
                if (strcmp(expenses[j].category, category) == 0) {
                    spent += expenses[j].amount;
                }
            }
            
            float percentage = (spent / budgets[i]) * 100;
            
            if (spent > budgets[i]) {
                printf("WARNING: You've exceeded your %s budget by $%.2f!\n", 
                       category, spent - budgets[i]);
            } else if (percentage >= 80) {
                printf("ALERT: You've used %.0f%% of your %s budget.\n", 
                       percentage, category);
            }
        }
    }
}

void addExpense() {
    if (expenseCount >= MAX_EXPENSES) {
        printf("Maximum expenses reached!\n");
        return;
    }
    
    displayCategories();
    
    int catChoice;
    printf("Select category (1-%d) or 0 to add new: ", categoryCount);
    if (scanf("%d", &catChoice) != 1) {
        printf("Invalid input!\n");
        while (getchar() != '\n');
        return;
    }
    
    if (catChoice == 0) {
        addCategory();
        catChoice = categoryCount;
    }
    
    if (catChoice < 1 || catChoice > categoryCount) {
        printf("Invalid category selection!\n");
        return;
    }
    
    float amount;
    printf("Enter amount (USD): ");
    if (scanf("%f", &amount) != 1 || amount <= 0) {
        printf("Invalid amount! Must be positive.\n");
        while (getchar() != '\n');
        return;
    }
    
    while (getchar() != '\n');
    
    expenses[expenseCount].id = nextId;
    strcpy(expenses[expenseCount].category, categories[catChoice - 1]);
    expenses[expenseCount].amount = amount;
    
    printf("Enter description: ");
    fgets(expenses[expenseCount].description, MAX_STRING, stdin);
    expenses[expenseCount].description[strcspn(expenses[expenseCount].description, "\n")] = 0;
    
    printf("Enter note (optional): ");
    fgets(expenses[expenseCount].note, MAX_STRING, stdin);
    expenses[expenseCount].note[strcspn(expenses[expenseCount].note, "\n")] = 0;
    
    printf("\nExpense added successfully! ID: %d\n", nextId);
    
    checkBudget(expenses[expenseCount].category);
    
    expenseCount++;
    nextId++;
}

void viewAllExpenses() {
    if (expenseCount == 0) {
        printf("\nNo expenses recorded yet.\n");
        return;
    }
    
    printf("\n===== ALL EXPENSES =====\n");
    printf("%-5s %-15s %-10s %-20s %s\n", "ID", "Category", "Amount", "Description", "Note");
    printf("------------------------------------------------------------------------\n");
    
    for (int i = 0; i < expenseCount; i++) {
        char desc[21], note[20];
        strncpy(desc, expenses[i].description, 19);
        desc[19] = '\0';
        strncpy(note, expenses[i].note, 18);
        note[18] = '\0';
        
        printf("%-5d %-15s $%-9.2f %-20s %s\n", 
               expenses[i].id, 
               expenses[i].category, 
               expenses[i].amount, 
               desc,
               note);
    }
    printf("========================\n");
}

void viewSummary() {
    if (expenseCount == 0) {
        printf("\nNo expenses to summarize.\n");
        return;
    }
    
    float total = 0;
    for (int i = 0; i < expenseCount; i++) {
        total += expenses[i].amount;
    }
    
    printf("\n===== SUMMARY =====\n");
    printf("Total Expenses: %d\n", expenseCount);
    printf("Total Spent: $%.2f\n", total);
    printf("Average: $%.2f\n", total / expenseCount);
    
    printf("\nSpending by Category:\n");
    for (int i = 0; i < categoryCount; i++) {
        float catTotal = 0;
        for (int j = 0; j < expenseCount; j++) {
            if (strcmp(expenses[j].category, categories[i]) == 0) {
                catTotal += expenses[j].amount;
            }
        }
        if (catTotal > 0) {
            printf("  %s: $%.2f\n", categories[i], catTotal);
        }
    }
    printf("===================\n");
}

void searchExpenses() {
    char keyword[MAX_STRING];
    printf("\nEnter search keyword (description or category): ");
    while (getchar() != '\n');
    fgets(keyword, MAX_STRING, stdin);
    keyword[strcspn(keyword, "\n")] = 0;
    
    char lowerKeyword[MAX_STRING];
    strcpy(lowerKeyword, keyword);
    toLowerCase(lowerKeyword);
    
    int found = 0;
    printf("\n===== SEARCH RESULTS =====\n");
    
    for (int i = 0; i < expenseCount; i++) {
        char lowerDesc[MAX_STRING], lowerCat[MAX_STRING];
        strcpy(lowerDesc, expenses[i].description);
        strcpy(lowerCat, expenses[i].category);
        toLowerCase(lowerDesc);
        toLowerCase(lowerCat);
        
        if (strstr(lowerDesc, lowerKeyword) != NULL || strstr(lowerCat, lowerKeyword) != NULL) {
            printf("ID: %d | %s | $%.2f | %s\n", 
                   expenses[i].id, 
                   expenses[i].category, 
                   expenses[i].amount, 
                   expenses[i].description);
            found = 1;
        }
    }
    
    if (!found) {
        printf("No expenses found matching '%s'\n", keyword);
    }
    printf("==========================\n");
}

void editExpense() {
    int id;
    printf("\nEnter expense ID to edit: ");
    if (scanf("%d", &id) != 1) {
        printf("Invalid input!\n");
        while (getchar() != '\n');
        return;
    }
    
    int index = -1;
    for (int i = 0; i < expenseCount; i++) {
        if (expenses[i].id == id) {
            index = i;
            break;
        }
    }
    
    if (index == -1) {
        printf("Expense ID not found.\n");
        return;
    }
    
    displayCategories();
    int catChoice;
    printf("Select new category (1-%d): ", categoryCount);
    if (scanf("%d", &catChoice) != 1 || catChoice < 1 || catChoice > categoryCount) {
        printf("Invalid category!\n");
        while (getchar() != '\n');
        return;
    }
    
    float amount;
    printf("Enter new amount: ");
    if (scanf("%f", &amount) != 1 || amount <= 0) {
        printf("Invalid amount!\n");
        while (getchar() != '\n');
        return;
    }
    
    while (getchar() != '\n');
    
    strcpy(expenses[index].category, categories[catChoice - 1]);
    expenses[index].amount = amount;
    
    printf("Enter new description: ");
    fgets(expenses[index].description, MAX_STRING, stdin);
    expenses[index].description[strcspn(expenses[index].description, "\n")] = 0;
    
    printf("Enter new note: ");
    fgets(expenses[index].note, MAX_STRING, stdin);
    expenses[index].note[strcspn(expenses[index].note, "\n")] = 0;
    
    printf("Expense updated successfully!\n");
}

void deleteExpense() {
    int id;
    printf("\nEnter expense ID to delete: ");
    if (scanf("%d", &id) != 1) {
        printf("Invalid input!\n");
        while (getchar() != '\n');
        return;
    }
    
    int index = -1;
    for (int i = 0; i < expenseCount; i++) {
        if (expenses[i].id == id) {
            index = i;
            break;
        }
    }
    
    if (index == -1) {
        printf("Expense ID not found.\n");
        return;
    }
    
    printf("Deleting: %s - $%.2f\n", expenses[index].description, expenses[index].amount);
    
    for (int i = index; i < expenseCount - 1; i++) {
        expenses[i] = expenses[i + 1];
    }
    expenseCount--;
    
    printf("Expense deleted successfully!\n");
}

void setBudget() {
    displayCategories();
    
    int catChoice;
    printf("Select category to set budget (1-%d): ", categoryCount);
    if (scanf("%d", &catChoice) != 1 || catChoice < 1 || catChoice > categoryCount) {
        printf("Invalid category selection.\n");
        while (getchar() != '\n');
        return;
    }
    
    float budget;
    printf("Enter budget amount for %s: $", categories[catChoice - 1]);
    if (scanf("%f", &budget) != 1 || budget < 0) {
        printf("Invalid budget amount.\n");
        while (getchar() != '\n');
        return;
    }
    
    budgets[catChoice - 1] = budget;
    printf("Budget set successfully!\n");
}

void generateReport() {
    printf("\n1. Category Report\n2. Budget Report\nSelect: ");
    int choice;
    if (scanf("%d", &choice) != 1) {
        printf("Invalid input!\n");
        while (getchar() != '\n');
        return;
    }
    
    if (choice == 1) {
        FILE *file = fopen("category_report.txt", "w");
        fprintf(file, "===== CATEGORY REPORT =====\n\n");
        
        for (int i = 0; i < categoryCount; i++) {
            fprintf(file, "Category: %s\n", categories[i]);
            fprintf(file, "------------------------------\n");
            
            float total = 0;
            int count = 0;
            
            for (int j = 0; j < expenseCount; j++) {
                if (strcmp(expenses[j].category, categories[i]) == 0) {
                    fprintf(file, "  $%.2f - %s\n", expenses[j].amount, expenses[j].description);
                    total += expenses[j].amount;
                    count++;
                }
            }
            
            if (count > 0) {
                fprintf(file, "Subtotal: $%.2f (%d expenses)\n\n", total, count);
            } else {
                fprintf(file, "No expenses in this category.\n\n");
            }
        }
        
        fclose(file);
        printf("Report saved to 'category_report.txt'\n");
        
    } else if (choice == 2) {
        FILE *file = fopen("budget_report.txt", "w");
        fprintf(file, "===== BUDGET REPORT =====\n\n");
        
        for (int i = 0; i < categoryCount; i++) {
            float spent = 0;
            for (int j = 0; j < expenseCount; j++) {
                if (strcmp(expenses[j].category, categories[i]) == 0) {
                    spent += expenses[j].amount;
                }
            }
            
            fprintf(file, "Category: %s\n", categories[i]);
            fprintf(file, "Budget: $%.2f\n", budgets[i]);
            fprintf(file, "Spent: $%.2f\n", spent);
            
            if (budgets[i] > 0) {
                fprintf(file, "Remaining: $%.2f\n", budgets[i] - spent);
                fprintf(file, "Status: %s\n", (spent > budgets[i]) ? "OVER BUDGET" : "Within budget");
            } else {
                fprintf(file, "No budget set\n");
            }
            fprintf(file, "\n");
        }
        
        fclose(file);
        printf("Report saved to 'budget_report.txt'\n");
    } else {
        printf("Invalid choice.\n");
    }
}

int main() {
    initializeCategories();
    loadData();
    
    printf("====== EXPENSE TRACKER PRO ======\n");
    
    int choice;
    do {
        printf("\n===== MENU =====\n");
        printf("1. Add Expense\n");
        printf("2. View All Expenses\n");
        printf("3. View Summary & Statistics\n");
        printf("4. Search/Filter Expenses\n");
        printf("5. Edit Expense\n");
        printf("6. Delete Expense\n");
        printf("7. Set Budget\n");
        printf("8. Generate Report\n");
        printf("9. Exit\n");
        printf("Enter choice: ");
        
        if (scanf("%d", &choice) != 1) {
            printf("Invalid input! Please enter a number.\n");
            while (getchar() != '\n');
            continue;
        }
        
        switch(choice) {
            case 1:
                addExpense();
                break;
            case 2:
                viewAllExpenses();
                break;
            case 3:
                viewSummary();
                break;
            case 4:
                searchExpenses();
                break;
            case 5:
                editExpense();
                break;
            case 6:
                deleteExpense();
                break;
            case 7:
                setBudget();
                break;
            case 8:
                generateReport();
                break;
            case 9:
                saveData();
                printf("\nData saved. Goodbye!\n");
                break;
            default:
                printf("Invalid choice. Try again.\n");
        }
        
    } while(choice != 9);
    
    return 0;
}