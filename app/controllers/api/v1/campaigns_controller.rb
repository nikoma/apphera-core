module Api
  module V1
    class CampaignsController < BaseController
      # Get all campaigns
      def index
        @campaigns = @current_user.accounts.where(id: params[:account_id]).first.campaigns
      end



      def create
        @account = @current_user.accounts.where(id: params[:account_id]).first
        @campaign = @account.campaigns.build(campaign_params)
        @campaign.account_id = @account.id
        render :json => @campaign.save
      end

      def edit
        @account = @current_user.accounts.where(id: params[:account_id]).first
        @campaign = @account.campaigns.find params[:campaign_id]
        @campaign.assign_attributes(campaign_params)
        @campaign.account_id = @account.id
        render :json => @campaign.save
      end

      def add_keywords
        @account = @current_user.accounts.where(id: params[:account_id]).first
        @campaign = @account.campaigns.find params[:campaign_id]
        keywords = params[:keywords]
        keywords.each do |k|
          kw = Keyword.find k
          @campaign.keywords << kw
          @campaign.save
        end
        render :json => @campaign
      end

      def update_keywords
        @account = @current_user.accounts.where(id: params[:account_id]).first
        @campaign = @account.campaigns.find params[:campaign_id]
        keywords = params[:keywords]
        @campaign.keywords.delete_all
        keywords.each do |k|
          kw = Keyword.find k
          @campaign.keywords << kw
          @campaign.save
        end
        render :json => @campaign
      end


      def destroy
        @account = @current_user.accounts.find params[:account_id]
        @campaign = @account.campaigns.find params[:campaign_id]
        render :json => @campaign.delete
      end

      private

      def campaign_params
        params.require(:campaign).permit(:name, :description, :start_date, :end_date)
      end
    end
  end
end
