import { LightningElement, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import requestObject from '@salesforce/schema/Licensing_Request__c';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import isReviewer from '@salesforce/apex/LuminaDeskController.isReviewer';
import review from '@salesforce/apex/LuminaDeskController.review';
import recent from '@salesforce/apex/LuminaDeskController.recent';
import advance from '@salesforce/apex/LuminaDeskController.advance';

export default class LuminaDesk extends NavigationMixin(LightningElement) {
    @wire(getObjectInfo, { objectApiName: requestObject }) requestInfo;
    get canCreate() { return this.requestInfo.data?.createable; }
    get canEdit() { return this.requestInfo.data?.updateable; }
    rows = [];
    busy = true;
    error;
    result;
    signing;
    reviewing;
    withdrawing;
    @wire(isReviewer) reviewer;
    get flowInputs() { return [{name: 'recordId', type: 'String', value: this.withdrawing}]; }
    withdraw(e) { this.withdrawing = e.currentTarget.dataset.id; }
    flowStatus(e) {
        if (e.detail.status.startsWith('FINISHED')) {
            this.close();
            this.refresh();
        }
    }
    openReview(e) { this.reviewing = e.currentTarget.dataset.id; }
    async decide(e) {
        const field = this.template.querySelector('lightning-textarea');
        if (!field.reportValidity()) return;
        this.busy = true;
        try {
            await review({requestId:this.reviewing, decision:e.target.label, comments:field.value});
            this.close();
            this.dispatchEvent(new ShowToastEvent({title:'Decision recorded',variant:'success'}));
            await this.refresh();
        } catch(error) {
            this.dispatchEvent(new ShowToastEvent({title:'Review failed',message:error.body?.message || error.message,variant:'error'}));
        } finally { this.busy = false; }
    }
    query = '';
    @wire(recent)
    load(result) {
        this.result = result;
        this.busy = false;
        this.error = result.error?.body?.message;
        const actions = { Draft: 'Check rights', 'Rights Cleared': 'Submit', Approved: 'Sign', Rejected: 'Revise' };
        this.rows = (result.data || []).map(r => ({
            ...r, pending: r.Stage__c === 'Pending Approval', draft: r.Stage__c === 'Draft', title: r.Rights_Window__r.Media_Title__r.Name,
            market: r.Rights_Window__r.Territory__c + ' / ' + r.Rights_Window__r.Channel__c,
            client: r.Licensee__r?.Name || 'Restricted client', action: actions[r.Stage__c],
            url: '/lightning/r/Licensing_Request__c/' + r.Id + '/view'
        }));
    }
    get filtered() {
        return this.rows.filter(r => [r.title,r.client,r.Name,r.Stage__c,r.market].join(' ').toLowerCase().includes(this.query));
    }
    get pending() { return this.rows.filter(r => r.Stage__c === 'Pending Approval').length; }
    get ready() { return this.rows.filter(r => r.Stage__c === 'Approved').length; }
    search(e) { this.query = e.target.value.toLowerCase().trim(); }
    create() {
        this[NavigationMixin.Navigate]({type:'standard__objectPage', attributes:{objectApiName:'Licensing_Request__c',actionName:'new'}});
    }
    async refresh() {
        this.busy = true;
        try { await refreshApex(this.result); } finally { this.busy = false; }
    }
    act(e) {
        const id = e.currentTarget.dataset.id;
        if (e.target.label === 'Sign') this.signing = id;
        else this.save(id,e.target.label);
    }
    close() { this.signing = null; this.reviewing = null; this.withdrawing = null; }
    sign() {
        const fields = [...this.template.querySelectorAll('.signature')];
        if (fields.every(field => field.reportValidity())) this.save(this.signing,'Sign',fields[0].value,fields[1].value);
    }
    async save(requestId,action,reference=null,signedOn=null) {
        this.busy = true;
        try {
            await advance({requestId,action,reference,signedOn});
            this.close();
            this.dispatchEvent(new ShowToastEvent({title:'Request updated',message:action + ' completed.',variant:'success'}));
            await this.refresh();
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({title:'Request unchanged',message:e.body?.message || e.message,variant:'error',mode:'sticky'}));
        } finally { this.busy = false; }
    }
}
